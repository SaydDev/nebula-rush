import 'ads.dart';

AdsService createAdsService() => SimulatedAds();

/// Versão sem SDK (web, testes): o "vídeo" termina sozinho depois de um instante.
class SimulatedAds implements AdsService {
  @override
  Future<void> init() async {}

  @override
  Future<bool> showRewarded() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return true;
  }

  @override
  Future<void> showInterstitial() async {}

  @override
  bool get privacyOptionsRequired => false;

  @override
  Future<void> showPrivacyOptions() async {}

  @override
  bool get simulated => true;
}
