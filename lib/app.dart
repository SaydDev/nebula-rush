import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'render/sprites.dart';
import 'screens/language_screen.dart';
import 'screens/shell.dart';
import 'screens/welcome_screen.dart';
import 'services/ads/ads.dart';
import 'services/audio.dart';
import 'services/profile_store.dart';
import 'theme/tokens.dart';

class NebulaApp extends StatefulWidget {
  const NebulaApp({
    super.key,
    required this.store,
    required this.sfx,
    required this.ads,
    required this.atlasLoader,
    required this.suggestedLanguage,
  });

  final ProfileStore store;
  final Sfx sfx;
  final AdsService ads;
  final Future<SpriteAtlas> Function(double) atlasLoader;
  final String suggestedLanguage;

  @override
  State<NebulaApp> createState() => _NebulaAppState();
}

class _NebulaAppState extends State<NebulaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) widget.store.flush();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: widget.store,
      ads: widget.ads,
      sfx: widget.sfx,
      atlasLoader: widget.atlasLoader,
      child: MaterialApp(
        title: 'Nebula Rush',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // Os textos do jogo são próprios (lib/i18n); a escala de fonte do sistema é
        // limitada para o layout do jogo não quebrar.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2)),
            child: child!,
          );
        },
        home: _RootGate(suggestedLanguage: widget.suggestedLanguage),
      ),
    );
  }
}

/// Primeira abertura: idioma → boas-vindas → jogo.
class _RootGate extends StatelessWidget {
  const _RootGate({required this.suggestedLanguage});
  final String suggestedLanguage;

  @override
  Widget build(BuildContext context) {
    final profile = context.profile;
    if (profile.language == null) return LanguageScreen(initial: suggestedLanguage, firstRun: true);
    if (!profile.welcomeDone) return const WelcomeScreen();
    return const Shell();
  }
}
