import 'dart:math' as math;

import 'enemies.dart';
import 'levels.dart';
import 'paths.dart';
import 'rng.dart';
import 'ships.dart';
import 'weapons.dart';

/// Simulação do jogo, sem nenhuma dependência do Flutter: recebe o movimento do dedo e o
/// tempo, e expõe o estado para o desenho. Unidades do mundo: a tela tem [worldWidth] de
/// largura; a altura depende da proporção do aparelho.
const worldWidth = 360.0;

enum GameMode { campaign, endless }

enum GamePhase { playing, bossWarning, victory, defeat }

/// Sons/vibrações que a tela toca depois de cada quadro.
enum GameEvent {
  shot,
  hit,
  explode,
  bigExplode,
  power,
  coin,
  shield,
  shieldBreak,
  drones,
  playerHit,
  warning,
  bossDown,
  nova,
  victory,
  defeat,
}

/// Faixa de aviso no meio da tela.
enum BannerKind { wave, boss, clear, endless }

enum PickupKind { power, coin, shield, drones }

enum EnemyState { entering, formation, diving, returning, passing, rushing }

class GameConfig {
  const GameConfig({
    required this.mode,
    required this.level,
    required this.ship,
    required this.shipLevel,
    required this.worldHeight,
  });

  final GameMode mode;

  /// Fase da campanha (1–60); ignorado no Infinito.
  final int level;
  final ShipDef ship;
  final int shipLevel;
  final double worldHeight;
}

class Player {
  double x = 0, y = 0;
  int lives = 3;
  int power = 1;
  bool alive = true;
  double invulnerable = 0;
  double shield = 0;
  double drones = 0;
  double respawn = 0;
  double fireCooldown = 0;
  double droneCooldown = 0;

  /// Inclinação visual (−1 a 1) conforme o movimento lateral.
  double bank = 0;
}

class PlayerShot {
  PlayerShot(this.x, this.y, this.vx, this.vy, this.spec, {this.fromDrone = false}) : baseX = x;
  double x, y, vx, vy;
  final ShotSpec spec;
  final bool fromDrone;
  double baseX;
  double age = 0;
  bool alive = true;
  late int pierce = spec.pierce;
  Enemy? lastHit;
  Object? target;
  late double damage = spec.damage;
}

class EnemyShot {
  EnemyShot(this.x, this.y, this.vx, this.vy, this.radius, this.style);
  double x, y, vx, vy;
  final double radius;

  /// 0 = bolinha rosa, 1 = agulha dourada, 2 = esfera grande violeta.
  final int style;
  bool alive = true;
}

class Enemy {
  Enemy(this.id, this.def, this.hp) : maxHp = hp;
  final int id;
  final EnemyDef def;
  double hp;
  final double maxHp;
  double x = -100, y = -100;
  EnemyState state = EnemyState.entering;
  FlightPath? path;
  double pathDistance = 0;
  double speed = 210;
  double delay = 0;
  double slotX = 0, slotY = 0;
  double fireCooldown = 0;
  int burstLeft = 0;
  double burstCooldown = 0;
  double flash = 0;
  double vx = 0, vy = 0;
  bool alive = true;

  /// Rotação visual (radianos; 0 = de frente para o jogador).
  double heading = 0;
  double wobble = 0;

  EnemyKind get kind => def.kind;
}

class Boss {
  Boss(this.def, this.plan) : hp = plan.hp, maxHp = plan.hp;
  final BossDef def;
  final BossPlan plan;
  double hp;
  final double maxHp;
  double x = worldWidth / 2, y = -120;
  double time = 0;
  bool entering = true;
  double flash = 0;
  bool alive = true;
  final cooldowns = <int, double>{};
  double spiralAngle = 0;
  double spiralLeft = 0;
  double spiralTick = 0;

  int get phase => hp > maxHp * 0.66 ? 0 : (hp > maxHp * 0.33 ? 1 : 2);
}

class Pickup {
  Pickup(this.kind, this.x, this.y, this.vx, this.vy, {this.value = 1});
  final PickupKind kind;
  double x, y, vx, vy;
  final int value;
  double age = 0;
  bool alive = true;
}

/// Partícula visual. [kind]: 0 = faísca, 1 = brilho, 2 = anel, 3 = fumaça.
class Particle {
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.size, this.color, this.kind) : maxLife = life;
  double x, y, vx, vy, life;
  final double maxLife;
  final double size;
  final int color;
  final int kind;
}

class GameWorld {
  GameWorld(this.config, {int? seed})
      : height = config.worldHeight,
        _rng = Rng(seed ?? (config.level * 31 + 5)),
        damageMult = damageMultiplier(config.shipLevel) {
    plan = config.mode == GameMode.campaign ? buildLevel(config.level) : null;
    tuning = plan?.tuning ?? tuningFor(endlessDifficulty(0));
    player
      ..x = worldWidth / 2
      ..y = height - 110
      ..power = startPower(config.shipLevel)
      ..invulnerable = 1.5;
    nova = 0.35;
    _startWave(0);
  }

  final GameConfig config;
  final double height;
  final Rng _rng;
  final double damageMult;
  late final LevelPlan? plan;
  late Tuning tuning;

  final player = Player();
  final shots = <PlayerShot>[];
  final enemyShots = <EnemyShot>[];
  final enemies = <Enemy>[];
  final pickups = <Pickup>[];
  final particles = <Particle>[];
  Boss? boss;

  final events = <GameEvent>[];

  GamePhase phase = GamePhase.playing;
  double time = 0;
  double shake = 0;

  /// Clarão de tela inteira (Nova, morte do chefe).
  double flash = 0;
  int score = 0;
  int coins = 0;
  int kills = 0;
  int livesLost = 0;
  bool revived = false;
  bool bossDefeated = false;

  /// Carga do especial Nova (0–1).
  double nova = 0;

  int waveIndex = 0;
  BannerKind? banner;
  int bannerValue = 0;
  int bannerSerial = 0;

  int _nextId = 1;
  int _powerPity = 0;
  double _phaseTimer = 0;
  double _defeatTimer = 0;
  double _diveTimer = 2.5;
  final _spawnQueue = <_Spawn>[];
  double _waveTime = 0;
  bool _waveDone = false;

  bool get isEndless => config.mode == GameMode.endless;
  int get totalWaves => plan?.waves.length ?? 0;
  int get stars => starsFor(livesLost: livesLost, revived: revived);
  bool get novaReady => nova >= 1 && player.alive && phase == GamePhase.playing;

  // ---------------------------------------------------------------- entrada

  /// Move a nave pelo deslocamento do dedo (já convertido para unidades do mundo).
  void movePlayer(double dx, double dy) {
    if (!player.alive || phase == GamePhase.defeat) return;
    player.x = clampD(player.x + dx, 14, worldWidth - 14);
    player.y = clampD(player.y + dy, height * 0.25, height - 36);
    player.bank = clampD(player.bank + dx * 0.08, -1, 1);
  }

  void triggerNova() {
    if (!novaReady) return;
    nova = 0;
    flash = 1;
    shake = math.max(shake, 10);
    player.invulnerable = math.max(player.invulnerable, 1.4);
    events.add(GameEvent.nova);
    for (final s in enemyShots) {
      if (s.alive) _spark(s.x, s.y, 0xFFB99BFF, 2, 60);
      s.alive = false;
    }
    for (final e in enemies) {
      if (!e.alive || e.y < -10) continue;
      _damageEnemy(e, e.maxHp * 0.6 + 160 * damageMult);
    }
    final b = boss;
    if (b != null && b.alive && !b.entering) _damageBoss(b, b.maxHp * 0.06);
    // Abates feitos pela própria Nova não recarregam a Nova.
    nova = 0;
    particles.add(Particle(player.x, player.y, 0, 0, 0.7, 520, 0xFFB99BFF, 2));
  }

  /// Volta à partida depois de assistir ao vídeo (1× por partida).
  void revive() {
    if (phase != GamePhase.defeat || revived) return;
    revived = true;
    phase = GamePhase.playing;
    player
      ..lives = 2
      ..alive = true
      ..x = worldWidth / 2
      ..y = height - 110
      ..invulnerable = 3
      ..shield = 4;
    for (final s in enemyShots) {
      s.alive = false;
    }
    nova = 1;
  }

  // ---------------------------------------------------------------- tempo

  /// Avança a simulação. Passos fixos de até 1/120 s deixam a física igual em 60 e 120 Hz.
  void update(double dt) {
    var left = math.min(dt, 0.1);
    while (left > 0) {
      final step = math.min(left, 1 / 120);
      _step(step);
      left -= step;
    }
  }

  void _step(double dt) {
    time += dt;
    shake = math.max(0, shake - dt * 30);
    flash = math.max(0, flash - dt * 2.2);
    player.bank *= math.pow(0.02, dt).toDouble();

    _updatePlayer(dt);
    _updateShots(dt);
    _updateWave(dt);
    _updateEnemies(dt);
    _updateBoss(dt);
    _updateEnemyShots(dt);
    _updatePickups(dt);
    _updateParticles(dt);
    _updatePhase(dt);

    shots.removeWhere((s) => !s.alive);
    enemyShots.removeWhere((s) => !s.alive);
    enemies.removeWhere((e) => !e.alive);
    pickups.removeWhere((p) => !p.alive);
  }

  void _updatePlayer(double dt) {
    final p = player;
    p.invulnerable = math.max(0, p.invulnerable - dt);
    p.shield = math.max(0, p.shield - dt);
    p.drones = math.max(0, p.drones - dt);
    if (!p.alive) {
      if (p.lives > 0) {
        p.respawn -= dt;
        if (p.respawn <= 0) {
          p
            ..alive = true
            ..x = worldWidth / 2
            ..y = height - 110
            ..invulnerable = 2.5;
        }
      }
      return;
    }
    if (phase == GamePhase.victory) return;

    p.fireCooldown -= dt;
    if (p.fireCooldown <= 0) {
      p.fireCooldown += fireInterval(config.ship.weapon, p.power);
      if (p.fireCooldown < 0) p.fireCooldown = 0;
      for (final spec in volley(config.ship.weapon, p.power)) {
        final (vx, vy) = shotVelocity(spec.angle, spec.speed);
        shots.add(PlayerShot(p.x + spec.dx, p.y - 22, vx, vy, spec)..damage = spec.damage * damageMult);
      }
      events.add(GameEvent.shot);
    }
    if (p.drones > 0) {
      p.droneCooldown -= dt;
      if (p.droneCooldown <= 0) {
        p.droneCooldown = 0.2;
        const spec = ShotSpec(dx: 0, angle: 0, speed: 900, damage: 7, radius: 3.5);
        for (final side in const [-1.0, 1.0]) {
          shots.add(PlayerShot(p.x + side * 34, p.y - 4, 0, -900, spec, fromDrone: true)..damage = 7 * damageMult);
        }
      }
    }
  }

  void _updateShots(double dt) {
    for (final s in shots) {
      if (!s.alive) continue;
      s.age += dt;
      if (s.spec.homing) _steer(s, dt);
      s.y += s.vy * dt;
      if (s.spec.wave != 0) {
        s.baseX += s.vx * dt;
        s.x = s.baseX + math.sin(s.age * 11) * s.spec.wave * math.min(1, s.age * 5);
      } else {
        s.x += s.vx * dt;
      }
      if (s.y < -30 || s.y > height + 30 || s.x < -30 || s.x > worldWidth + 30) {
        s.alive = false;
        continue;
      }
      _collideShot(s);
    }
  }

  void _steer(PlayerShot s, double dt) {
    var target = s.target;
    if (target is Enemy && !target.alive) target = null;
    if (target is Boss && (!target.alive || target.entering)) target = null;
    if (target == null && s.age > 0.08) {
      var best = double.infinity;
      for (final e in enemies) {
        if (!e.alive || e.y < 0 || e.y > s.y) continue;
        final d = dist2(s.x, s.y, e.x, e.y);
        if (d < best) {
          best = d;
          target = e;
        }
      }
      final b = boss;
      if (target == null && b != null && b.alive && !b.entering) target = b;
      s.target = target;
    }
    if (target == null) return;
    final (tx, ty) = target is Enemy ? (target.x, target.y) : ((target as Boss).x, target.y);
    final desired = math.atan2(tx - s.x, -(ty - s.y));
    final current = math.atan2(s.vx, -s.vy);
    var diff = desired - current;
    while (diff > math.pi) {
      diff -= 2 * math.pi;
    }
    while (diff < -math.pi) {
      diff += 2 * math.pi;
    }
    final turn = clampD(diff, -6 * dt, 6 * dt);
    final speed = math.min(900.0, math.sqrt(s.vx * s.vx + s.vy * s.vy) + 600 * dt);
    final (vx, vy) = shotVelocity(current + turn, speed);
    s
      ..vx = vx
      ..vy = vy;
  }

  void _collideShot(PlayerShot s) {
    for (final e in enemies) {
      if (!e.alive || identical(e, s.lastHit) || e.y < -20) continue;
      final r = e.def.radius + s.spec.radius;
      if (dist2(s.x, s.y, e.x, e.y) > r * r) continue;
      _hitEnemy(e, s);
      if (!s.alive) return;
    }
    final b = boss;
    if (b != null && b.alive && !b.entering) {
      final nx = (s.x - b.x) / b.def.rx, ny = (s.y - b.y) / b.def.ry;
      if (nx * nx + ny * ny <= 1) {
        _damageBoss(b, s.damage);
        _spark(s.x, s.y, 0xFFFFFFFF, 2, 90);
        s.alive = false;
      }
    }
  }

  void _hitEnemy(Enemy e, PlayerShot s) {
    _damageEnemy(e, s.damage);
    _spark(s.x, s.y, 0xFFFFFFFF, 2, 90);
    if (s.spec.splash > 0) {
      particles.add(Particle(s.x, s.y, 0, 0, 0.3, s.spec.splash * 2, 0xFFB99BFF, 2));
      final r2 = s.spec.splash * s.spec.splash;
      for (final o in enemies) {
        if (o.alive && !identical(o, e) && dist2(s.x, s.y, o.x, o.y) <= r2) _damageEnemy(o, s.damage * 0.5);
      }
    }
    if (s.pierce > 0) {
      s.pierce--;
      s.lastHit = e;
    } else {
      s.alive = false;
    }
  }

  void _damageEnemy(Enemy e, double amount) {
    if (!e.alive) return;
    e.hp -= amount;
    e.flash = 0.08;
    if (e.hp > 0) {
      events.add(GameEvent.hit);
      return;
    }
    e.alive = false;
    kills++;
    score += e.def.score;
    nova = math.min(1, nova + (e.kind == EnemyKind.elite ? 0.12 : 0.022));
    final big = e.kind == EnemyKind.elite || e.kind == EnemyKind.crab;
    _explode(e.x, e.y, e.def.color, big ? 1.6 : 1);
    events.add(big ? GameEvent.bigExplode : GameEvent.explode);
    if (big) shake = math.max(shake, 5);
    _dropLoot(e);
  }

  void _damageBoss(Boss b, double amount) {
    b.hp -= amount;
    b.flash = 0.06;
    events.add(GameEvent.hit);
    if (b.hp > 0) return;
    b.alive = false;
    bossDefeated = true;
    score += 5000 + config.level * 200;
    kills++;
    flash = 1;
    shake = 18;
    events.add(GameEvent.bossDown);
    for (var i = 0; i < 6; i++) {
      _explode(b.x + _rng.range(-b.def.rx, b.def.rx), b.y + _rng.range(-b.def.ry, b.def.ry), b.def.color, 2);
    }
    particles.add(Particle(b.x, b.y, 0, 0, 0.9, 420, b.def.color, 2));
    for (var i = 0; i < 24; i++) {
      final a = _rng.range(0, math.pi * 2);
      final v = _rng.range(60, 220);
      pickups.add(Pickup(PickupKind.coin, b.x, b.y, math.sin(a) * v, math.cos(a) * v - 60));
    }
    if (player.power < maxPower) pickups.add(Pickup(PickupKind.power, b.x, b.y, 0, 40));
    for (final s in enemyShots) {
      s.alive = false;
    }
    boss = null;
    _waveDone = true;
    _phaseTimer = 2.2;
  }

  void _dropLoot(Enemy e) {
    _powerPity++;
    final pityNeeded = 10 + player.power * 3;
    if (player.power < maxPower && (_powerPity >= pityNeeded || _rng.chance(0.015))) {
      _powerPity = 0;
      pickups.add(Pickup(PickupKind.power, e.x, e.y, 0, 60));
      return;
    }
    if (e.kind == EnemyKind.elite) {
      for (var i = 0; i < 6; i++) {
        final a = _rng.range(0, math.pi * 2);
        pickups.add(Pickup(PickupKind.coin, e.x, e.y, math.sin(a) * 120, math.cos(a) * 120 - 40));
      }
      return;
    }
    final r = _rng.next();
    if (r < 0.012 && player.shield <= 0) {
      pickups.add(Pickup(PickupKind.shield, e.x, e.y, 0, 60));
    } else if (r < 0.024 && player.drones <= 0) {
      pickups.add(Pickup(PickupKind.drones, e.x, e.y, 0, 60));
    } else if (r < 0.024 + e.def.coinChance) {
      pickups.add(Pickup(PickupKind.coin, e.x, e.y, _rng.range(-30, 30), _rng.range(-40, 10)));
    }
  }

  // ---------------------------------------------------------------- ondas

  void _startWave(int index) {
    waveIndex = index;
    _waveTime = 0;
    _waveDone = false;
    _spawnQueue.clear();
    final WavePlan wave;
    if (isEndless) {
      tuning = tuningFor(endlessDifficulty(index));
      bossDefeated = false;
      if (endlessBossAt(index)) {
        _announce(BannerKind.boss, index + 1);
        phase = GamePhase.bossWarning;
        _phaseTimer = 2.4;
        events.add(GameEvent.warning);
        return;
      }
      wave = endlessWave(index);
      _announce(BannerKind.endless, index + 1);
    } else {
      final waves = plan!.waves;
      if (index >= waves.length) {
        if (plan!.boss != null && !bossDefeated) {
          _announce(BannerKind.boss, 0);
          phase = GamePhase.bossWarning;
          _phaseTimer = 2.4;
          events.add(GameEvent.warning);
        } else {
          _win();
        }
        return;
      }
      wave = waves[index];
      _announce(BannerKind.wave, index + 1);
    }
    _queueWave(wave);
  }

  void _announce(BannerKind kind, int value) {
    banner = kind;
    bannerValue = value;
    bannerSerial++;
  }

  void _queueWave(WavePlan wave) {
    const lead = 1.1;
    switch (wave.kind) {
      case WaveKind.formation:
        final rows = wave.grid.length;
        final cols = wave.grid.first.length;
        const spacingX = 42.0, spacingY = 40.0;
        final left = worldWidth / 2 - (cols - 1) * spacingX / 2;
        for (var r = 0; r < rows; r++) {
          final entry = wave.entries[r];
          var order = 0;
          for (var c = 0; c < cols; c++) {
            final kind = wave.grid[r][c];
            if (kind == null) continue;
            final sx = left + c * spacingX;
            final sy = 82 + r * spacingY;
            final pts = _scaled(shapePoints(entry));
            // A linha entra em fila pelo mesmo molde e cada um segue para o seu lugar.
            final path = entry == PathShape.dropCenter
                ? FlightPath([(sx, -30.0), (sx, sy - 40), (sx, sy)])
                : FlightPath([...pts.take(pts.length - 1), (sx, sy)]);
            _spawnQueue.add(_Spawn(lead + r * 0.85 + order * 0.13, kind, EnemyState.entering, path, sx, sy));
            order++;
          }
        }
      case WaveKind.stream:
        final base = _scaled(shapePoints(wave.shape));
        for (var i = 0; i < wave.count; i++) {
          _spawnQueue.add(_Spawn(lead + i * 0.32, wave.enemy, EnemyState.passing, FlightPath(base), 0, 0));
          if (wave.twin) {
            final mirrored = _scaled(mirrorPoints(shapePoints(wave.shape)));
            _spawnQueue.add(_Spawn(lead + i * 0.32 + 0.16, wave.enemy, EnemyState.passing, FlightPath(mirrored), 0, 0));
          }
        }
      case WaveKind.rush:
        for (var i = 0; i < wave.count; i++) {
          _spawnQueue.add(_Spawn(lead + i * 0.38, EnemyKind.dart, EnemyState.rushing, null, 0, 0));
        }
    }
    _spawnQueue.sort((a, b) => a.at.compareTo(b.at));
  }

  List<(double, double)> _scaled(List<(double, double)> pts) => [for (final p in pts) (p.$1 * worldWidth, p.$2 * height)];

  void _updateWave(double dt) {
    if (phase != GamePhase.playing) return;
    _waveTime += dt;
    while (_spawnQueue.isNotEmpty && _spawnQueue.first.at <= _waveTime) {
      _spawn(_spawnQueue.removeAt(0));
    }
    if (boss != null) return;
    if (!_waveDone && _spawnQueue.isEmpty && enemies.isEmpty) {
      _waveDone = true;
      _phaseTimer = 1.3;
    }
    if (_waveDone && enemies.isEmpty && boss == null) {
      _phaseTimer -= dt;
      if (_phaseTimer <= 0) _startWave(waveIndex + 1);
    }
  }

  void _spawn(_Spawn s) {
    final def = enemyDefs[s.kind]!;
    final e = Enemy(_nextId++, def, def.hp * tuning.hpScale)
      ..state = s.state
      ..path = s.path
      ..slotX = s.slotX
      ..slotY = s.slotY
      ..speed = s.state == EnemyState.passing ? 190 : 260
      ..fireCooldown = _rng.range(0.8, 1.6) * def.fireEvery / tuning.aggression;
    if (s.state == EnemyState.rushing) {
      e
        ..x = clampD(player.x + _rng.range(-60, 60), 20, worldWidth - 20)
        ..y = -24
        ..vy = 120 + 120 * tuning.aggression;
    } else {
      final (x, y) = s.path!.at(0);
      e
        ..x = x
        ..y = y;
    }
    enemies.add(e);
  }

  double get _swayX => math.sin(time * 0.7) * 22;
  double get _swayY => math.sin(time * 1.1) * 4;

  void _updateEnemies(double dt) {
    final fireAllowed = phase == GamePhase.playing && player.alive;
    final formation = <Enemy>[];
    for (final e in enemies) {
      if (!e.alive) continue;
      e.flash = math.max(0, e.flash - dt);
      e.wobble += dt;
      final ox = e.x, oy = e.y;
      switch (e.state) {
        case EnemyState.entering:
        case EnemyState.returning:
          e.pathDistance += e.speed * dt;
          final path = e.path!;
          final (px, py) = path.at(e.pathDistance);
          final blend = smoothstep((e.pathDistance / path.length - 0.7) / 0.3);
          e.x = px + _swayX * blend;
          e.y = py + _swayY * blend;
          if (e.pathDistance >= path.length) e.state = EnemyState.formation;
        case EnemyState.formation:
          e.x = e.slotX + _swayX;
          e.y = e.slotY + _swayY;
          formation.add(e);
        case EnemyState.diving:
          e.pathDistance += e.speed * dt;
          final path = e.path!;
          final (px, py) = path.at(e.pathDistance);
          e.x = px;
          e.y = py;
          if (e.pathDistance >= path.length) {
            // Saiu por baixo: volta por cima até o seu lugar na formação.
            e
              ..state = EnemyState.returning
              ..pathDistance = 0
              ..path = FlightPath([(e.slotX, -30), (e.slotX, e.slotY - 50), (e.slotX, e.slotY)]);
          }
        case EnemyState.passing:
          e.pathDistance += e.speed * dt;
          final path = e.path!;
          final (px, py) = path.at(e.pathDistance);
          e.x = px;
          e.y = py;
          if (e.pathDistance >= path.length) e.alive = false;
        case EnemyState.rushing:
          e.vy += 260 * dt;
          if (e.y < player.y - 120) e.vx += clampD(player.x - e.x, -1, 1) * 260 * dt;
          e.vx *= math.pow(0.4, dt).toDouble();
          e.x += e.vx * dt;
          e.y += e.vy * dt;
          if (e.y > height + 40) e.alive = false;
      }
      if (!e.alive) continue;
      final mvx = e.x - ox, mvy = e.y - oy;
      if (mvx * mvx + mvy * mvy > 0.0001 && e.state != EnemyState.formation) {
        final target = math.atan2(-mvx, mvy);
        e.heading += _angleDiff(target, e.heading) * math.min(1, dt * 8);
      } else {
        e.heading += _angleDiff(0, e.heading) * math.min(1, dt * 5);
      }
      if (fireAllowed) _enemyFire(e, dt);
      _collideBody(e);
    }
    if (phase == GamePhase.playing && formation.isNotEmpty) {
      _diveTimer -= dt;
      if (_diveTimer <= 0) {
        _diveTimer = tuning.diveEvery * _rng.range(0.7, 1.3);
        _dive(_rng.pick(formation));
      }
    }
  }

  static double _angleDiff(double a, double b) {
    var d = a - b;
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    return d;
  }

  void _dive(Enemy e) {
    if (e.kind == EnemyKind.elite || !player.alive) return;
    final side = e.x < worldWidth / 2 ? 1.0 : -1.0;
    final tx = clampD(player.x + _rng.range(-50, 50), 20, worldWidth - 20);
    e
      ..state = EnemyState.diving
      ..pathDistance = 0
      ..speed = e.kind == EnemyKind.dart ? 330 : 240
      ..path = FlightPath([
        (e.x, e.y),
        (e.x + side * 50, e.y - 26),
        (e.x + side * 70, e.y + 60),
        (lerpD(e.x, tx, 0.6), height * 0.55),
        (tx, height * 0.82),
        (tx + side * -40, height + 40),
      ]);
  }

  void _enemyFire(Enemy e, double dt) {
    if (e.y < 16 || e.y > height * 0.72) return;
    if (e.state == EnemyState.entering && e.pathDistance < (e.path?.length ?? 0) * 0.5) return;
    if (e.burstLeft > 0) {
      e.burstCooldown -= dt;
      if (e.burstCooldown <= 0) {
        e.burstLeft--;
        e.burstCooldown = 0.14;
        _aimed(e.x, e.y + 8, 0, tuning.bulletSpeed * 1.1, 1);
      }
      return;
    }
    e.fireCooldown -= dt * (e.state == EnemyState.diving ? 1.8 : 1);
    if (e.fireCooldown > 0) return;
    e.fireCooldown = e.def.fireEvery * _rng.range(0.7, 1.3) / tuning.aggression;
    if (enemyShots.length > 260) return;
    final v = tuning.bulletSpeed;
    switch (e.def.fire) {
      case FirePattern.none:
        break;
      case FirePattern.single:
        enemyShots.add(EnemyShot(e.x, e.y + 10, 0, v, 4.5, 0));
      case FirePattern.aimed:
        _aimed(e.x, e.y + 10, 0, v, 1);
      case FirePattern.triple:
        for (final off in const [-0.26, 0.0, 0.26]) {
          _aimed(e.x, e.y + 12, off, v * 0.9, 0);
        }
      case FirePattern.burst:
        e
          ..burstLeft = 3
          ..burstCooldown = 0;
      case FirePattern.ring:
        _ring(e.x, e.y, 10, v * 0.75, time, 2);
    }
  }

  void _aimed(double x, double y, double offset, double speed, int style) {
    final a = math.atan2(player.x - x, player.y - y) + offset;
    enemyShots.add(EnemyShot(x, y, math.sin(a) * speed, math.cos(a) * speed, style == 2 ? 7 : 4.5, style));
  }

  void _ring(double x, double y, int n, double speed, double offset, int style) {
    for (var i = 0; i < n; i++) {
      final a = offset + i * math.pi * 2 / n;
      enemyShots.add(EnemyShot(x, y, math.sin(a) * speed, math.cos(a) * speed, style == 2 ? 7 : 4.5, style));
    }
  }

  void _collideBody(Enemy e) {
    final p = player;
    if (!p.alive) return;
    final r = e.def.radius * 0.75 + 10;
    if (dist2(e.x, e.y, p.x, p.y) > r * r) return;
    if (p.invulnerable > 0 && p.shield <= 0) return;
    _damageEnemy(e, e.kind == EnemyKind.elite ? 120 * damageMult : e.hp + 1);
    _hurtPlayer();
  }

  // ---------------------------------------------------------------- chefe

  void _spawnBoss() {
    final BossPlan bp;
    if (isEndless) {
      final kind = BossKind.values[(waveIndex ~/ 6) % BossKind.values.length];
      bp = BossPlan(kind: kind, hp: bossDefs[kind]!.hp * tuning.hpScale, tier: waveIndex >= 17 ? 1 : 0);
    } else {
      bp = plan!.boss!;
    }
    boss = Boss(bossDefs[bp.kind]!, bp);
  }

  void _updateBoss(double dt) {
    final b = boss;
    if (b == null || !b.alive) return;
    b.time += dt;
    b.flash = math.max(0, b.flash - dt);
    final baseY = 118.0;
    if (b.entering) {
      b.y += (baseY - b.y) * math.min(1, dt * 1.6);
      if ((baseY - b.y).abs() < 2) {
        b.entering = false;
        b.time = 0;
      }
      return;
    }
    final amp = worldWidth * (b.def.kind == BossKind.manta ? 0.3 : 0.24);
    b.x = worldWidth / 2 + math.sin(b.time * (0.45 + b.phase * 0.1)) * amp;
    b.y = baseY + math.sin(b.time * 0.9) * 12;
    if (!player.alive || phase != GamePhase.playing) return;
    _bossAttacks(b, dt);
    // Encostar no chefe machuca.
    final nx = (player.x - b.x) / (b.def.rx + 8), ny = (player.y - b.y) / (b.def.ry + 8);
    if (nx * nx + ny * ny <= 1) _hurtPlayer();
  }

  /// Ataques do chefe: cada um tem a sua recarga; fases novas liberam ataques extras.
  void _bossAttacks(Boss b, double dt) {
    final phase = b.phase + b.plan.tier;
    final speed = tuning.bulletSpeed;
    final rate = 1 + phase * 0.18;

    // Espiral contínua (quando ativa).
    if (b.spiralLeft > 0) {
      b.spiralLeft -= dt;
      b.spiralTick -= dt;
      if (b.spiralTick <= 0) {
        b.spiralTick = 0.075;
        b.spiralAngle += 0.27;
        final arms = phase >= 2 ? 3 : 2;
        for (var i = 0; i < arms; i++) {
          final a = b.spiralAngle + i * math.pi * 2 / arms;
          enemyShots.add(EnemyShot(b.x, b.y + 10, math.sin(a) * speed * 0.8, math.cos(a) * speed * 0.8, 4.5, 0));
        }
      }
    }

    bool ready(int id, double every) {
      final left = (b.cooldowns[id] ?? every * 0.5) - dt * rate;
      if (left > 0) {
        b.cooldowns[id] = left;
        return false;
      }
      b.cooldowns[id] = every * _rng.range(0.85, 1.15);
      return true;
    }

    switch (b.def.kind) {
      case BossKind.warden:
        if (ready(0, 1.7)) {
          for (var i = -2; i <= 2; i++) {
            _aimed(b.x, b.y + 30, i * 0.17, speed, 1);
          }
        }
        if (phase >= 1 && ready(1, 3.2)) _ring(b.x, b.y, 18, speed * 0.7, b.time, 0);
        if (phase >= 2 && ready(2, 5.5)) b.spiralLeft = 2.2;
      case BossKind.manta:
        if (ready(0, 0.55)) {
          final x = b.x + _rng.range(-b.def.rx, b.def.rx);
          enemyShots.add(EnemyShot(x, b.y + 16, _rng.range(-20, 20), speed * 0.95, 4.5, 0));
          enemyShots.add(EnemyShot(x + 14, b.y + 16, _rng.range(-20, 20), speed * 0.95, 4.5, 0));
        }
        if (ready(1, 2.4)) {
          for (final side in const [-1.0, 1.0]) {
            for (var i = -1; i <= 1; i++) {
              _aimed(b.x + side * b.def.rx * 0.8, b.y + 10, i * 0.2, speed * 1.05, 1);
            }
          }
        }
        if (phase >= 1 && ready(2, 6)) _summon(3 + phase);
      case BossKind.hydra:
        if (ready(0, 1.2)) {
          for (final hx in const [-0.7, 0.0, 0.7]) {
            _aimed(b.x + hx * b.def.rx, b.y + 24, 0, speed * 1.1, 1);
          }
        }
        if (ready(1, 4.2)) b.spiralLeft = 1.8;
        if (phase >= 1 && ready(2, 3.6)) _ring(b.x, b.y + 10, 12, speed * 0.55, 0, 2);
      case BossKind.overlord:
        if (ready(0, 1.4)) {
          for (var i = -3; i <= 3; i++) {
            _aimed(b.x, b.y + 30, i * 0.13, speed, 1);
          }
        }
        if (ready(1, 2.8)) _ring(b.x, b.y, 22, speed * 0.75, b.time * 0.7, 0);
        if (phase >= 1 && ready(2, 5)) b.spiralLeft = 2.5;
        if (phase >= 2 && ready(3, 6.5)) _summon(5);
    }
  }

  void _summon(int count) {
    for (var i = 0; i < count; i++) {
      _spawnQueue.add(_Spawn(_waveTime + 0.25 * i, EnemyKind.dart, EnemyState.rushing, null, 0, 0));
    }
  }

  // ---------------------------------------------------------------- tiros inimigos e coletáveis

  void _updateEnemyShots(double dt) {
    final p = player;
    for (final s in enemyShots) {
      if (!s.alive) continue;
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      if (s.y > height + 20 || s.y < -40 || s.x < -20 || s.x > worldWidth + 20) {
        s.alive = false;
        continue;
      }
      if (!p.alive) continue;
      final hitR = (p.shield > 0 ? 30 : 5) + s.radius;
      if (dist2(s.x, s.y, p.x, p.y) <= hitR * hitR) {
        s.alive = false;
        if (p.shield > 0) {
          _spark(s.x, s.y, 0xFF38E1FF, 4, 120);
          continue;
        }
        if (p.invulnerable > 0) continue;
        _hurtPlayer();
      }
    }
  }

  void _hurtPlayer() {
    final p = player;
    if (!p.alive || phase == GamePhase.victory) return;
    if (p.shield > 0) {
      p.shield = 0;
      p.invulnerable = 1;
      events.add(GameEvent.shieldBreak);
      particles.add(Particle(p.x, p.y, 0, 0, 0.4, 90, 0xFF38E1FF, 2));
      return;
    }
    if (p.invulnerable > 0) return;
    p
      ..alive = false
      ..lives -= 1
      ..respawn = 1.2
      ..power = math.max(1, p.power - 1)
      ..drones = 0;
    livesLost++;
    shake = 14;
    _explode(p.x, p.y, config.ship.primary, 2.2);
    events.add(GameEvent.playerHit);
    // Limpa os tiros perto da nave para o renascimento ser justo.
    for (final s in enemyShots) {
      s.alive = false;
    }
    if (p.lives <= 0) _defeatTimer = 1.4;
  }

  void _updatePickups(double dt) {
    final p = player;
    final magnetAll = phase == GamePhase.victory || (_waveDone && enemies.isEmpty);
    for (final k in pickups) {
      if (!k.alive) continue;
      k.age += dt;
      final dx = p.x - k.x, dy = p.y - k.y;
      final d2 = dx * dx + dy * dy;
      final magnet = k.kind == PickupKind.coin && (magnetAll || d2 < 100 * 100);
      if (p.alive && magnet) {
        final d = math.sqrt(d2) + 0.001;
        k.vx += dx / d * 1400 * dt;
        k.vy += dy / d * 1400 * dt;
        k.vx *= math.pow(0.1, dt).toDouble();
        k.vy *= math.pow(0.1, dt).toDouble();
      } else {
        k.vx *= math.pow(0.3, dt).toDouble();
        k.vy += (80 - k.vy) * math.min(1, dt * 2);
      }
      k.x += k.vx * dt;
      k.y += k.vy * dt;
      if (k.y > height + 30) {
        k.alive = false;
        continue;
      }
      if (p.alive && d2 < 30 * 30) {
        k.alive = false;
        _collect(k);
      }
    }
  }

  void _collect(Pickup k) {
    final p = player;
    switch (k.kind) {
      case PickupKind.coin:
        coins += k.value;
        score += 10;
        events.add(GameEvent.coin);
      case PickupKind.power:
        if (p.power < maxPower) {
          p.power++;
        } else {
          score += 500;
        }
        events.add(GameEvent.power);
        particles.add(Particle(p.x, p.y, 0, 0, 0.35, 70, 0xFFFF5CA8, 2));
      case PickupKind.shield:
        p.shield = 8;
        events.add(GameEvent.shield);
      case PickupKind.drones:
        p.drones = 15;
        events.add(GameEvent.drones);
    }
  }

  // ---------------------------------------------------------------- fase

  void _updatePhase(double dt) {
    switch (phase) {
      case GamePhase.bossWarning:
        _phaseTimer -= dt;
        if (_phaseTimer <= 0) {
          phase = GamePhase.playing;
          _spawnBoss();
        }
      case GamePhase.playing:
        if (player.lives <= 0 && !player.alive) {
          _defeatTimer -= dt;
          if (_defeatTimer <= 0) {
            phase = GamePhase.defeat;
            events.add(GameEvent.defeat);
          }
        }
      case GamePhase.victory:
      case GamePhase.defeat:
        break;
    }
  }

  void _win() {
    phase = GamePhase.victory;
    _announce(BannerKind.clear, 0);
    events.add(GameEvent.victory);
    player.invulnerable = 99;
  }

  // ---------------------------------------------------------------- partículas

  void _explode(double x, double y, int color, double scale) {
    if (particles.length > 650) particles.removeRange(0, 120);
    particles.add(Particle(x, y, 0, 0, 0.32, 46 * scale, 0xFFFFFFFF, 1));
    particles.add(Particle(x, y, 0, 0, 0.45, 60 * scale, color, 2));
    final n = (12 * scale).round();
    for (var i = 0; i < n; i++) {
      final a = _rng.range(0, math.pi * 2);
      final v = _rng.range(60, 260) * scale;
      particles.add(Particle(x, y, math.sin(a) * v, math.cos(a) * v, _rng.range(0.3, 0.7), _rng.range(2, 4.5), color, 0));
    }
    for (var i = 0; i < (4 * scale).round(); i++) {
      final a = _rng.range(0, math.pi * 2);
      particles.add(Particle(x, y, math.sin(a) * 40, math.cos(a) * 40, _rng.range(0.5, 0.9), _rng.range(10, 18) * scale,
          color, 3));
    }
  }

  void _spark(double x, double y, int color, int n, double speed) {
    if (particles.length > 650) return;
    for (var i = 0; i < n; i++) {
      final a = _rng.range(0, math.pi * 2);
      particles.add(Particle(x, y, math.sin(a) * speed, math.cos(a) * speed, 0.18, 2, color, 0));
    }
  }

  void _updateParticles(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      final drag = math.pow(0.05, dt).toDouble();
      p.vx *= drag;
      p.vy *= drag;
    }
    particles.removeWhere((p) => p.life <= 0);
  }

  // ---------------------------------------------------------------- resultado

  /// Segundos jogados (para as estatísticas).
  double get elapsed => time;

  /// Ondas completas no Infinito.
  int get wavesCleared => waveIndex;

  /// Atalho de desenvolvimento/testes: pula direto para o chefe da fase.
  void debugSkipToBoss() {
    if (plan == null) return;
    enemies.clear();
    _spawnQueue.clear();
    _startWave(plan!.waves.length);
  }
}

class _Spawn {
  _Spawn(this.at, this.kind, this.state, this.path, this.slotX, this.slotY);
  final double at;
  final EnemyKind kind;
  final EnemyState state;
  final FlightPath? path;
  final double slotX, slotY;
}
