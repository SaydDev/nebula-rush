import 'dart:math' as math;

import 'economy.dart';
import 'levels.dart';
import 'ships.dart';

/// Ajustes do jogador.
class Settings {
  const Settings({this.sound = true, this.haptics = true, this.sensitivity = 1.2, this.shake = true});

  final bool sound;
  final bool haptics;

  /// Quanto a nave anda para cada milímetro do dedo (0,8–1,8).
  final double sensitivity;

  /// Tremor de tela nas explosões.
  final bool shake;

  Settings copyWith({bool? sound, bool? haptics, double? sensitivity, bool? shake}) => Settings(
        sound: sound ?? this.sound,
        haptics: haptics ?? this.haptics,
        sensitivity: sensitivity ?? this.sensitivity,
        shake: shake ?? this.shake,
      );

  Map<String, Object?> toJson() => {'sound': sound, 'haptics': haptics, 'sensitivity': sensitivity, 'shake': shake};

  factory Settings.fromJson(Object? raw) {
    final m = raw is Map ? raw : const {};
    return Settings(
      sound: m['sound'] is bool ? m['sound'] as bool : true,
      haptics: m['haptics'] is bool ? m['haptics'] as bool : true,
      sensitivity: m['sensitivity'] is num ? (m['sensitivity'] as num).toDouble().clamp(0.8, 1.8) : 1.2,
      shake: m['shake'] is bool ? m['shake'] as bool : true,
    );
  }
}

class Stats {
  const Stats({this.runs = 0, this.kills = 0, this.bosses = 0, this.coinsEarned = 0, this.seconds = 0});
  final int runs;
  final int kills;
  final int bosses;
  final int coinsEarned;
  final int seconds;

  Stats add({int runs = 0, int kills = 0, int bosses = 0, int coins = 0, int seconds = 0}) => Stats(
        runs: this.runs + runs,
        kills: this.kills + kills,
        bosses: this.bosses + bosses,
        coinsEarned: coinsEarned + coins,
        seconds: this.seconds + seconds,
      );

  Map<String, Object?> toJson() =>
      {'runs': runs, 'kills': kills, 'bosses': bosses, 'coinsEarned': coinsEarned, 'seconds': seconds};

  factory Stats.fromJson(Object? raw) {
    final m = raw is Map ? raw : const {};
    int i(String k) => m[k] is num ? (m[k] as num).toInt() : 0;
    return Stats(runs: i('runs'), kills: i('kills'), bosses: i('bosses'), coinsEarned: i('coinsEarned'), seconds: i('seconds'));
  }
}

/// Progresso salvo no aparelho. Imutável: cada ação devolve um novo perfil.
class Profile {
  const Profile({
    this.language,
    this.welcomeDone = false,
    this.coins = 0,
    this.unlocked = 1,
    this.stars = const {},
    this.equipped = 'falcon',
    this.owned = const {'falcon'},
    this.shipLevels = const {},
    this.bestEndless = 0,
    this.stats = const Stats(),
    this.giftDay,
    this.giftStreak = 0,
    this.freeCoinsDay,
    this.freeCoinsUsed = 0,
    this.settings = const Settings(),
  });

  /// Código do idioma escolhido (null = ainda não escolheu).
  final String? language;
  final bool welcomeDone;
  final int coins;

  /// Maior fase liberada na campanha.
  final int unlocked;

  /// Estrelas por fase (1–3).
  final Map<int, int> stars;
  final String equipped;
  final Set<String> owned;
  final Map<String, int> shipLevels;
  final int bestEndless;
  final Stats stats;
  final String? giftDay;
  final int giftStreak;
  final String? freeCoinsDay;
  final int freeCoinsUsed;
  final Settings settings;

  int levelOf(String shipId) => shipLevels[shipId] ?? 1;
  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  bool get campaignDone => stars.containsKey(levelCount);

  Profile copyWith({
    String? language,
    bool? welcomeDone,
    int? coins,
    int? unlocked,
    Map<int, int>? stars,
    String? equipped,
    Set<String>? owned,
    Map<String, int>? shipLevels,
    int? bestEndless,
    Stats? stats,
    String? giftDay,
    int? giftStreak,
    String? freeCoinsDay,
    int? freeCoinsUsed,
    Settings? settings,
  }) =>
      Profile(
        language: language ?? this.language,
        welcomeDone: welcomeDone ?? this.welcomeDone,
        coins: coins ?? this.coins,
        unlocked: unlocked ?? this.unlocked,
        stars: stars ?? this.stars,
        equipped: equipped ?? this.equipped,
        owned: owned ?? this.owned,
        shipLevels: shipLevels ?? this.shipLevels,
        bestEndless: bestEndless ?? this.bestEndless,
        stats: stats ?? this.stats,
        giftDay: giftDay ?? this.giftDay,
        giftStreak: giftStreak ?? this.giftStreak,
        freeCoinsDay: freeCoinsDay ?? this.freeCoinsDay,
        freeCoinsUsed: freeCoinsUsed ?? this.freeCoinsUsed,
        settings: settings ?? this.settings,
      );

  // ------------------------------------------------------------ ações

  /// Resultado de uma fase vencida: estrelas (fica a melhor), libera a próxima e paga.
  (Profile, int reward) winLevel({
    required int level,
    required int stars,
    required int collected,
    required int kills,
    required int seconds,
  }) {
    final firstClear = !this.stars.containsKey(level);
    final reward = levelReward(level: level, stars: stars, firstClear: firstClear);
    final best = math.max(stars, this.stars[level] ?? 0);
    final total = reward + collected;
    return (
      copyWith(
        stars: {...this.stars, level: best},
        unlocked: math.max(unlocked, math.min(levelCount, level + 1)),
        coins: coins + total,
        stats: stats.add(runs: 1, kills: kills, bosses: isBossLevel(level) ? 1 : 0, coins: total, seconds: seconds),
      ),
      reward,
    );
  }

  /// Partida perdida (campanha) ou encerrada (Infinito): guarda as moedas coletadas.
  Profile endRun({required int collected, required int kills, required int seconds, int bosses = 0, int? endlessScore}) {
    final bonus = endlessScore == null ? 0 : endlessReward(endlessScore);
    return copyWith(
      coins: coins + collected + bonus,
      bestEndless: endlessScore == null ? null : math.max(bestEndless, endlessScore),
      stats: stats.add(runs: 1, kills: kills, bosses: bosses, coins: collected + bonus, seconds: seconds),
    );
  }

  Profile addCoins(int amount) =>
      copyWith(coins: coins + amount, stats: amount > 0 ? stats.add(coins: amount) : null);

  bool canBuy(ShipDef ship) => !owned.contains(ship.id) && coins >= ship.price;

  Profile? buy(ShipDef ship) {
    if (!canBuy(ship)) return null;
    return copyWith(coins: coins - ship.price, owned: {...owned, ship.id}, equipped: ship.id);
  }

  Profile? equip(ShipDef ship) => owned.contains(ship.id) ? copyWith(equipped: ship.id) : null;

  Profile? upgrade(ShipDef ship) {
    if (!owned.contains(ship.id)) return null;
    final level = levelOf(ship.id);
    final cost = upgradeCost(ship, level);
    if (cost == null || coins < cost) return null;
    return copyWith(coins: coins - cost, shipLevels: {...shipLevels, ship.id: level + 1});
  }

  /// O presente de hoje ainda não foi aberto?
  bool giftAvailable(String today) => giftDay != today;

  /// Sequência que o presente de hoje vai ter (zera se pulou um dia).
  int nextGiftStreak(String today) {
    final last = giftDay;
    if (last == null) return 1;
    final gap = daysBetween(last, today);
    if (gap == 0) return giftStreak;
    return gap == 1 ? giftStreak + 1 : 1;
  }

  (Profile, int)? openGift(String today, {bool doubled = false}) {
    if (!giftAvailable(today)) return null;
    final streak = nextGiftStreak(today);
    final value = dailyGiftValue(streak) * (doubled ? 2 : 1);
    return (copyWith(giftDay: today, giftStreak: streak, coins: coins + value, stats: stats.add(coins: value)), value);
  }

  int freeCoinsLeft(String today) => freeCoinsDay == today ? math.max(0, freeCoinsPerDay - freeCoinsUsed) : freeCoinsPerDay;

  Profile? claimFreeCoins(String today) {
    if (freeCoinsLeft(today) <= 0) return null;
    final used = freeCoinsDay == today ? freeCoinsUsed + 1 : 1;
    return copyWith(
      freeCoinsDay: today,
      freeCoinsUsed: used,
      coins: coins + freeCoinsAmount,
      stats: stats.add(coins: freeCoinsAmount),
    );
  }

  /// Apaga o progresso, mas mantém idioma, boas-vindas e ajustes.
  Profile reset() => Profile(language: language, welcomeDone: welcomeDone, settings: settings);

  // ------------------------------------------------------------ JSON

  Map<String, Object?> toJson() => {
        'v': 1,
        'language': language,
        'welcomeDone': welcomeDone,
        'coins': coins,
        'unlocked': unlocked,
        'stars': {for (final e in stars.entries) '${e.key}': e.value},
        'equipped': equipped,
        'owned': owned.toList(),
        'shipLevels': shipLevels,
        'bestEndless': bestEndless,
        'stats': stats.toJson(),
        'giftDay': giftDay,
        'giftStreak': giftStreak,
        'freeCoinsDay': freeCoinsDay,
        'freeCoinsUsed': freeCoinsUsed,
        'settings': settings.toJson(),
      };

  /// Leitura tolerante: qualquer campo estranho volta ao padrão em vez de travar o jogo.
  factory Profile.fromJson(Object? raw) {
    final m = raw is Map ? raw : const {};
    int i(String k, int fallback) => m[k] is num ? (m[k] as num).toInt() : fallback;
    String? s(String k) => m[k] is String ? m[k] as String : null;

    final stars = <int, int>{};
    final rawStars = m['stars'];
    if (rawStars is Map) {
      for (final e in rawStars.entries) {
        final level = int.tryParse('${e.key}');
        final value = e.value;
        if (level != null && level >= 1 && level <= levelCount && value is num) {
          stars[level] = value.toInt().clamp(1, 3);
        }
      }
    }
    final validIds = {for (final ship in ships) ship.id};
    final owned = <String>{'falcon'};
    final rawOwned = m['owned'];
    if (rawOwned is List) owned.addAll(rawOwned.whereType<String>().where(validIds.contains));
    final levels = <String, int>{};
    final rawLevels = m['shipLevels'];
    if (rawLevels is Map) {
      for (final e in rawLevels.entries) {
        if (validIds.contains(e.key) && e.value is num) levels['${e.key}'] = (e.value as num).toInt().clamp(1, maxShipLevel);
      }
    }
    final equipped = s('equipped');
    return Profile(
      language: s('language'),
      welcomeDone: m['welcomeDone'] == true,
      coins: math.max(0, i('coins', 0)),
      unlocked: i('unlocked', 1).clamp(1, levelCount),
      stars: stars,
      equipped: equipped != null && owned.contains(equipped) ? equipped : 'falcon',
      owned: owned,
      shipLevels: levels,
      bestEndless: math.max(0, i('bestEndless', 0)),
      stats: Stats.fromJson(m['stats']),
      giftDay: s('giftDay'),
      giftStreak: math.max(0, i('giftStreak', 0)),
      freeCoinsDay: s('freeCoinsDay'),
      freeCoinsUsed: math.max(0, i('freeCoinsUsed', 0)),
      settings: Settings.fromJson(m['settings']),
    );
  }
}

/// Perfil de demonstração (capturas de tela e apresentação): meio da campanha, várias naves.
Profile demoProfile(String? language) => Profile(
      language: language ?? 'pt',
      welcomeDone: true,
      coins: 24850,
      unlocked: 23,
      stars: {for (var l = 1; l <= 22; l++) l: l % 4 == 0 ? 2 : 3},
      owned: const {'falcon', 'blade', 'storm', 'comet'},
      equipped: 'storm',
      shipLevels: const {'falcon': 7, 'blade': 5, 'storm': 6, 'comet': 3},
      bestEndless: 184320,
      giftStreak: 3,
      stats: const Stats(runs: 0, kills: 4210, bosses: 4, coinsEarned: 61200, seconds: 9800),
    );
