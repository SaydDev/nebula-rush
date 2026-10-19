import 'ads_simulated.dart' if (dart.library.io) 'ads_mobile.dart' as impl;

/// Anúncios (única fonte de receita). As regras de quando mostrar ficam em
/// game/ad_policy.dart; aqui só existe o "como".
abstract class AdsService {
  /// Pede o consentimento (UMP/GDPR) quando necessário e inicializa o SDK.
  Future<void> init();

  /// Mostra um vídeo premiado. Devolve true só se o jogador ganhou a recompensa.
  Future<bool> showRewarded();

  /// Mostra um intersticial se houver um carregado (nunca bloqueia o jogo).
  Future<void> showInterstitial();

  /// O formulário de privacidade dos anúncios precisa aparecer em Ajustes?
  bool get privacyOptionsRequired;

  Future<void> showPrivacyOptions();

  /// true na web e em plataformas sem AdMob: o vídeo é simulado (para testes/apresentação).
  bool get simulated;
}

AdsService createAdsService() => impl.createAdsService();
