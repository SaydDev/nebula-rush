import 'dart:math' as math;

import 'enemies.dart';
import 'paths.dart';
import 'rng.dart';

/// Campanha: 60 fases em 6 setores de 10. Chefe a cada 5 fases; a 10ª de cada setor
/// tem um chefe mais forte. Tudo gerado de forma determinística a partir do número da fase.
const levelCount = 60;
const levelsPerSector = 10;
const sectorCount = levelCount ~/ levelsPerSector;

int sectorOf(int level) => (level - 1) ~/ levelsPerSector;

bool isBossLevel(int level) => level % 5 == 0;

enum WaveKind { formation, stream, rush }

class WavePlan {
  const WavePlan.formation({required this.grid, required this.entries})
      : kind = WaveKind.formation,
        enemy = EnemyKind.scout,
        shape = PathShape.sCurve,
        count = 0,
        twin = false;

  const WavePlan.stream({required this.enemy, required this.shape, required this.count, this.twin = false})
      : kind = WaveKind.stream,
        grid = const [],
        entries = const [];

  const WavePlan.rush({required this.count})
      : kind = WaveKind.rush,
        enemy = EnemyKind.dart,
        shape = PathShape.dropCenter,
        twin = false,
        grid = const [],
        entries = const [];

  final WaveKind kind;

  /// Formação: linhas de cima para baixo; null = lugar vazio.
  final List<List<EnemyKind?>> grid;

  /// Formação: molde de entrada de cada linha.
  final List<PathShape> entries;

  /// Passagem: tipo, molde e quantidade.
  final EnemyKind enemy;
  final PathShape shape;
  final int count;

  /// Passagem espelhada ao mesmo tempo (dos dois lados).
  final bool twin;

  int get enemyTotal => switch (kind) {
        WaveKind.formation => grid.fold(0, (sum, row) => sum + row.whereType<EnemyKind>().length),
        WaveKind.stream => twin ? count * 2 : count,
        WaveKind.rush => count,
      };
}

class Tuning {
  const Tuning({required this.hpScale, required this.aggression, required this.bulletSpeed, required this.diveEvery});

  /// Multiplicador de vida dos inimigos.
  final double hpScale;

  /// Multiplicador da frequência de tiros.
  final double aggression;
  final double bulletSpeed;

  /// Segundos entre mergulhos de inimigos da formação.
  final double diveEvery;
}

class BossPlan {
  const BossPlan({required this.kind, required this.hp, required this.tier});
  final BossKind kind;
  final double hp;

  /// 0 = chefe de meio de setor; 1 = chefe final do setor (mais ataques).
  final int tier;
}

class LevelPlan {
  const LevelPlan({required this.waves, required this.tuning, this.boss});
  final List<WavePlan> waves;
  final Tuning tuning;
  final BossPlan? boss;
}

/// Dificuldade de 0 (fase 1) a 1 (fase 60); o modo Infinito passa de 1.
Tuning tuningFor(double d) => Tuning(
      hpScale: 1 + 6 * d,
      aggression: 0.7 + 0.95 * d,
      bulletSpeed: 150 + 115 * d,
      diveEvery: math.max(0.9, 3.2 - 2.0 * d),
    );

double difficultyOf(int level) => (level - 1) / (levelCount - 1);

BossKind bossKindFor(int level) => BossKind.values[((level ~/ 5) - 1) % BossKind.values.length];

LevelPlan buildLevel(int level) {
  final d = difficultyOf(level);
  final rng = Rng(level * 7919 + 13);
  final waveCount = math.min(7, 4 + level ~/ 10);
  final waves = <WavePlan>[for (var i = 0; i < waveCount; i++) _wave(rng, level, d, i, waveCount)];
  final tuning = tuningFor(d);
  BossPlan? boss;
  if (isBossLevel(level)) {
    final kind = bossKindFor(level);
    final tier = level % 10 == 0 ? 1 : 0;
    boss = BossPlan(kind: kind, hp: bossDefs[kind]!.hp * tuning.hpScale * (tier == 1 ? 1.35 : 1), tier: tier);
  }
  return LevelPlan(waves: waves, tuning: tuning, boss: boss);
}

/// Onda número [index] do modo Infinito (a dificuldade continua subindo).
WavePlan endlessWave(int index) {
  final rng = Rng(index * 104729 + 7);
  final level = math.min(levelCount, 1 + index * 2);
  return _wave(rng, level, endlessDifficulty(index), index % 4, 4);
}

double endlessDifficulty(int index) => math.min(1.5, index / 30);

bool endlessBossAt(int index) => index > 0 && index % 6 == 5;

List<EnemyKind> _pool(int level) => [
      EnemyKind.scout,
      if (level >= 2) EnemyKind.wasp,
      if (level >= 4) EnemyKind.crab,
      if (level >= 7) EnemyKind.eye,
    ];

WavePlan _wave(Rng rng, int level, double d, int index, int total) {
  // A primeira onda é sempre uma formação; depois varia.
  final roll = rng.next();
  if (index > 0 && level >= 3 && roll < 0.18) {
    return WavePlan.rush(count: 6 + (d * 10).round() + rng.intRange(0, 3));
  }
  if (index > 0 && roll < 0.42) {
    final shapes = [PathShape.sCurve, PathShape.zigzag, PathShape.cross];
    return WavePlan.stream(
      enemy: rng.pick(_pool(level)),
      shape: rng.pick(shapes),
      count: 6 + (d * 6).round(),
      twin: level >= 6 && rng.chance(0.5),
    );
  }
  final rows = math.min(4, 2 + (d * 2.6).floor() + (index == total - 1 ? 1 : 0));
  final cols = math.min(8, 5 + (d * 3.5).floor());
  final pool = _pool(level);
  final grid = <List<EnemyKind?>>[];
  for (var r = 0; r < rows; r++) {
    // Linhas de cima com inimigos mais fortes.
    final strong = pool[math.max(0, pool.length - 1 - r)];
    final weak = pool.first;
    final rowKind = rng.chance(0.6) ? strong : rng.pick(pool);
    grid.add([
      for (var c = 0; c < cols; c++)
        (r == rows - 1 && rng.chance(0.25)) ? weak : (rng.chance(0.08 * (1 - d)) ? null : rowKind),
    ]);
  }
  // Elite no meio da linha de cima a partir da fase 12.
  if (level >= 12 && rng.chance(0.35 + d * 0.4)) {
    grid.first[cols ~/ 2] = EnemyKind.elite;
    if (cols.isEven) grid.first[cols ~/ 2 - 1] = null;
  }
  const entryChoices = [
    [PathShape.swoopLeft, PathShape.swoopRight],
    [PathShape.loopLeft, PathShape.loopRight],
    [PathShape.sideLeft, PathShape.sideRight],
  ];
  final pair = rng.pick(entryChoices);
  final entries = <PathShape>[
    for (var r = 0; r < rows; r++) r == 0 && rng.chance(0.3) ? PathShape.dropCenter : pair[r % 2],
  ];
  return WavePlan.formation(grid: grid, entries: entries);
}

/// Estrelas ao vencer: sem perder vidas = 3; perdeu uma = 2; senão 1. Continuar com
/// vídeo limita a 1 estrela.
int starsFor({required int livesLost, required bool revived}) {
  if (revived) return 1;
  if (livesLost == 0) return 3;
  if (livesLost == 1) return 2;
  return 1;
}
