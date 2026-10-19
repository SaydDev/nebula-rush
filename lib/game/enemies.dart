/// Tipos de alienígenas. Os números são da fase 1; [hpScale] cresce com a fase.
enum EnemyKind { scout, wasp, crab, eye, dart, elite }

/// Como cada tipo atira.
enum FirePattern { none, single, aimed, triple, burst, ring }

class EnemyDef {
  const EnemyDef({
    required this.kind,
    required this.hp,
    required this.radius,
    required this.score,
    required this.fire,
    required this.fireEvery,
    required this.color,
    this.coinChance = 0.28,
  });

  final EnemyKind kind;
  final double hp;
  final double radius;
  final int score;
  final FirePattern fire;

  /// Segundos médios entre disparos (dividido pela agressividade da fase).
  final double fireEvery;
  final int color;
  final double coinChance;
}

const enemyDefs = <EnemyKind, EnemyDef>{
  EnemyKind.scout: EnemyDef(
      kind: EnemyKind.scout, hp: 18, radius: 13, score: 50, fire: FirePattern.single, fireEvery: 4.6, color: 0xFF3DFFB5),
  EnemyKind.wasp: EnemyDef(
      kind: EnemyKind.wasp, hp: 26, radius: 14, score: 70, fire: FirePattern.aimed, fireEvery: 3.9, color: 0xFFFF5CA8),
  EnemyKind.crab: EnemyDef(
      kind: EnemyKind.crab, hp: 72, radius: 19, score: 120, fire: FirePattern.triple, fireEvery: 4.3, color: 0xFFB99BFF),
  EnemyKind.eye: EnemyDef(
      kind: EnemyKind.eye, hp: 44, radius: 16, score: 100, fire: FirePattern.burst, fireEvery: 4.8, color: 0xFFFFC857),
  EnemyKind.dart: EnemyDef(
      kind: EnemyKind.dart, hp: 14, radius: 12, score: 60, fire: FirePattern.none, fireEvery: 99, color: 0xFFFF5C7A),
  EnemyKind.elite: EnemyDef(
      kind: EnemyKind.elite,
      hp: 300,
      radius: 26,
      score: 450,
      fire: FirePattern.ring,
      fireEvery: 3.4,
      color: 0xFF38E1FF,
      coinChance: 1),
};

/// Chefes. Cada um tem um conjunto de ataques que muda conforme perde vida.
enum BossKind { warden, manta, hydra, overlord }

class BossDef {
  const BossDef({required this.kind, required this.hp, required this.rx, required this.ry, required this.color});
  final BossKind kind;
  final double hp;

  /// Semieixos da elipse de colisão.
  final double rx;
  final double ry;
  final int color;
}

const bossDefs = <BossKind, BossDef>{
  BossKind.warden: BossDef(kind: BossKind.warden, hp: 1500, rx: 66, ry: 38, color: 0xFFFF5CA8),
  BossKind.manta: BossDef(kind: BossKind.manta, hp: 1750, rx: 84, ry: 30, color: 0xFF38E1FF),
  BossKind.hydra: BossDef(kind: BossKind.hydra, hp: 2000, rx: 74, ry: 40, color: 0xFF3DFFB5),
  BossKind.overlord: BossDef(kind: BossKind.overlord, hp: 2400, rx: 80, ry: 46, color: 0xFFFFC857),
};
