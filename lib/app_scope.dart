import 'package:flutter/widgets.dart';

import 'game/profile.dart';
import 'i18n/languages.dart';
import 'i18n/strings.dart';
import 'render/sprites.dart';
import 'services/ads/ads.dart';
import 'services/audio.dart';
import 'services/profile_store.dart';

/// Serviços do app disponíveis para todas as telas. Reconstrói quem depende do perfil
/// sempre que ele muda.
class AppScope extends InheritedNotifier<ProfileStore> {
  const AppScope({
    super.key,
    required ProfileStore store,
    required this.ads,
    required this.sfx,
    required this.atlasLoader,
    required super.child,
  }) : super(notifier: store);

  final AdsService ads;
  final Sfx sfx;

  /// Atlas de sprites da partida (gerado uma vez, na resolução da tela).
  final Future<SpriteAtlas> Function(double resolution) atlasLoader;

  ProfileStore get store => notifier!;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// Acesso sem assinar mudanças (para callbacks).
  static AppScope read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;
}

extension AppContext on BuildContext {
  AppScope get app => AppScope.of(this);
  Profile get profile => AppScope.of(this).store.profile;
  Strings get t => stringsFor(AppScope.of(this).store.profile.language);
}
