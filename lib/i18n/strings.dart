/// Todos os textos do jogo. Cada idioma é uma instância de [Strings] com TODOS os campos
/// obrigatórios — se faltar um texto, o projeto nem compila. O português (pt.dart) é a fonte.
class Strings {
  Strings({
    required this.madeBy,
    required this.back,
    required this.close,
    required this.continueLabel,
    required this.numberSeparator,
    required this.tabPlay,
    required this.tabHangar,
    required this.tabSettings,
    required this.campaign,
    required this.campaignProgress,
    required this.campaignDone,
    required this.endless,
    required this.endlessDescription,
    required this.best,
    required this.play,
    required this.chooseLevel,
    required this.starsTotal,
    required this.hint,
    required this.giftTitle,
    required this.giftReady,
    required this.giftBody,
    required this.giftOpen,
    required this.giftDouble,
    required this.giftOpened,
    required this.giftComeBack,
    required this.giftStreak,
    required this.sectorLabel,
    required this.sectorNames,
    required this.level,
    required this.boss,
    required this.locked,
    required this.bossNames,
    required this.hangarTitle,
    required this.shipNames,
    required this.shipDescriptions,
    required this.weaponNames,
    required this.shipLevel,
    required this.maxLevel,
    required this.upgrade,
    required this.buy,
    required this.equip,
    required this.equipped,
    required this.notEnough,
    required this.bought,
    required this.upgraded,
    required this.statPower,
    required this.statRate,
    required this.statCoverage,
    required this.damageBonus,
    required this.freeCoins,
    required this.freeCoinsBody,
    required this.freeCoinsWatch,
    required this.freeCoinsDone,
    required this.wave,
    required this.endlessWave,
    required this.bossIncoming,
    required this.stageClear,
    required this.paused,
    required this.resume,
    required this.restart,
    required this.quit,
    required this.nova,
    required this.novaReady,
    required this.tutorialDrag,
    required this.tutorialPower,
    required this.pickupPower,
    required this.pickupMaxPower,
    required this.pickupShield,
    required this.pickupDrones,
    required this.destroyed,
    required this.continueBody,
    required this.continueAd,
    required this.giveUp,
    required this.adFailed,
    required this.adLoading,
    required this.victory,
    required this.gameOver,
    required this.score,
    required this.kills,
    required this.coinsCollected,
    required this.levelReward,
    required this.scoreBonus,
    required this.wavesReached,
    required this.coinsTotal,
    required this.doubleCoins,
    required this.doubled,
    required this.nextLevel,
    required this.retry,
    required this.menu,
    required this.newBest,
    required this.campaignFinished,
    required this.settingsTitle,
    required this.language,
    required this.sound,
    required this.haptics,
    required this.shake,
    required this.sensitivity,
    required this.statsTitle,
    required this.statRuns,
    required this.statKills,
    required this.statBosses,
    required this.statCoins,
    required this.statTime,
    required this.duration,
    required this.reset,
    required this.resetConfirm,
    required this.resetDone,
    required this.aboutTitle,
    required this.terms,
    required this.privacy,
    required this.adPrivacy,
    required this.yourData,
    required this.support,
    required this.version,
    required this.offline,
    required this.languageTitle,
    required this.languageSubtitle,
    required this.welcomeTitle,
    required this.welcomeSubtitle,
    required this.welcomeOffline,
    required this.welcomeStart,
    required this.legal,
    required this.adSimulated,
  });

  // Geral
  final String Function(String company) madeBy;
  final String back;
  final String close;
  final String continueLabel;

  /// Separador de milhar (ex.: "." em português, "," em inglês).
  final String numberSeparator;

  // Abas
  final String tabPlay;
  final String tabHangar;
  final String tabSettings;

  // Início
  final String campaign;
  final String Function(int sector, int level) campaignProgress;
  final String campaignDone;
  final String endless;
  final String endlessDescription;
  final String best;
  final String play;
  final String chooseLevel;
  final String Function(int stars, int max) starsTotal;
  final String hint;
  final String giftTitle;
  final String giftReady;
  final String Function(int coins) giftBody;
  final String giftOpen;
  final String giftDouble;
  final String Function(int coins) giftOpened;
  final String giftComeBack;
  final String Function(int days) giftStreak;

  // Campanha
  final String Function(int n) sectorLabel;
  final List<String> sectorNames;
  final String Function(int n) level;
  final String boss;
  final String locked;
  final Map<String, String> bossNames;

  // Hangar
  final String hangarTitle;
  final Map<String, String> shipNames;
  final Map<String, String> shipDescriptions;
  final Map<String, String> weaponNames;
  final String Function(int level) shipLevel;
  final String maxLevel;
  final String upgrade;
  final String buy;
  final String equip;
  final String equipped;
  final String notEnough;
  final String Function(String ship) bought;
  final String Function(String ship, int level) upgraded;
  final String statPower;
  final String statRate;
  final String statCoverage;
  final String Function(int percent) damageBonus;
  final String freeCoins;
  final String Function(int coins, int left) freeCoinsBody;
  final String freeCoinsWatch;
  final String freeCoinsDone;

  // Partida
  final String Function(int n, int total) wave;
  final String Function(int n) endlessWave;
  final String bossIncoming;
  final String stageClear;
  final String paused;
  final String resume;
  final String restart;
  final String quit;
  final String nova;
  final String novaReady;
  final String tutorialDrag;
  final String tutorialPower;
  final String pickupPower;
  final String pickupMaxPower;
  final String pickupShield;
  final String pickupDrones;
  final String destroyed;
  final String continueBody;
  final String continueAd;
  final String giveUp;
  final String adFailed;
  final String adLoading;

  // Resultado
  final String victory;
  final String gameOver;
  final String score;
  final String kills;
  final String coinsCollected;
  final String levelReward;
  final String scoreBonus;
  final String wavesReached;
  final String Function(int coins) coinsTotal;
  final String doubleCoins;
  final String Function(int coins) doubled;
  final String nextLevel;
  final String retry;
  final String menu;
  final String newBest;
  final String campaignFinished;

  // Ajustes
  final String settingsTitle;
  final String language;
  final String sound;
  final String haptics;
  final String shake;
  final String sensitivity;
  final String statsTitle;
  final String statRuns;
  final String statKills;
  final String statBosses;
  final String statCoins;
  final String statTime;
  final String Function(int seconds) duration;
  final String reset;
  final String resetConfirm;
  final String resetDone;
  final String aboutTitle;
  final String terms;
  final String privacy;
  final String adPrivacy;
  final String yourData;
  final String support;
  final String Function(String version) version;
  final String offline;

  // Primeira abertura
  final String languageTitle;
  final String languageSubtitle;
  final String welcomeTitle;
  final String welcomeSubtitle;
  final String welcomeOffline;
  final String welcomeStart;

  /// Frase com os links: "{terms}" e "{privacy}" viram os links.
  final String legal;

  /// Aviso na versão web/teste, onde o vídeo é simulado.
  final String adSimulated;

  /// Número com separador de milhar.
  String number(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(numberSeparator);
      buffer.write(digits[i]);
    }
    return '${negative ? '-' : ''}$buffer';
  }
}
