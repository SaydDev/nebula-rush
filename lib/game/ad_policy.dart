/// Regras dos anúncios — a única fonte de receita do jogo. Puras e testadas.
///
/// 1. Continuar (premiado, opcional): ao perder todas as vidas, assistir a um vídeo devolve
///    a nave com 2 vidas e escudo. 1× por partida, e só se a partida já andou.
/// 2. Dobrar moedas (premiado, opcional): na tela de resultado, 1× por partida.
/// 3. Presente diário em dobro e moedas grátis no hangar (premiados, opcionais).
/// 4. Intersticial: ao sair da tela de resultado — uma pausa natural, nunca no meio da
///    partida — com limite de frequência para não cansar o jogador.
abstract final class RevivePolicy {
  /// Segundos mínimos de partida para oferecer o vídeo de continuar.
  static const minSeconds = 20.0;
  static const perRun = 1;
}

bool canOfferRevive({required double seconds, required int revivesUsed}) =>
    revivesUsed < RevivePolicy.perRun && seconds >= RevivePolicy.minSeconds;

abstract final class InterstitialPolicy {
  /// Partidas (desde que o app abriu) antes do primeiro intersticial.
  static const graceRuns = 2;

  /// Partidas entre um intersticial e outro.
  static const everyRuns = 3;

  /// Intervalo mínimo entre intersticiais.
  static const minSeconds = 150;
}

bool shouldShowInterstitial({
  required int runsThisSession,
  required int runsSinceLast,
  required double secondsSinceLast,
  required bool watchedRewarded,
}) {
  if (watchedRewarded) return false;
  if (runsThisSession <= InterstitialPolicy.graceRuns) return false;
  return runsSinceLast >= InterstitialPolicy.everyRuns && secondsSinceLast >= InterstitialPolicy.minSeconds;
}
