import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'game/profile.dart';
import 'i18n/languages.dart';
import 'render/sprites.dart';
import 'services/ads/ads.dart';
import 'services/audio.dart';
import 'services/profile_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Jogo vertical, como os de nave do gênero.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF05070F),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  final store = await ProfileStore.load();
  // Build de demonstração (capturas da loja/apresentação): `--dart-define=NEBULA_DEMO=true`.
  if (const bool.fromEnvironment('NEBULA_DEMO') && store.profile.stats.runs == 0) {
    store.set(demoProfile(store.profile.language));
  }
  // Primeira abertura: sugere o idioma do aparelho (o jogador confirma na tela de idioma).
  final suggested = matchLanguage(PlatformDispatcher.instance.locales.map((l) => l.toLanguageTag()));

  final sfx = Sfx()
    ..enabled = store.profile.settings.sound
    ..haptics = store.profile.settings.haptics;
  final ads = createAdsService();

  final atlases = <double, Future<SpriteAtlas>>{};
  Future<SpriteAtlas> atlasLoader(double resolution) {
    final key = (resolution * 4).roundToDouble() / 4;
    return atlases.putIfAbsent(key, () => SpriteAtlas.build(key));
  }

  runApp(NebulaApp(store: store, sfx: sfx, ads: ads, atlasLoader: atlasLoader, suggestedLanguage: suggested));

  // Carregamentos que não precisam segurar a primeira tela.
  sfx.load();
  if (store.profile.welcomeDone) ads.init();
}
