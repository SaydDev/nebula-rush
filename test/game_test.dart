import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_rush/game/enemies.dart';
import 'package:nebula_rush/game/levels.dart';
import 'package:nebula_rush/game/paths.dart';
import 'package:nebula_rush/game/ships.dart';
import 'package:nebula_rush/game/weapons.dart';
import 'package:nebula_rush/game/world.dart';

GameWorld _world({int level = 1, GameMode mode = GameMode.campaign, String ship = 'falcon', int shipLevel = 1}) =>
    GameWorld(GameConfig(mode: mode, level: level, ship: shipById(ship), shipLevel: shipLevel, worldHeight: 720));

/// Piloto automático simples: segue o inimigo mais próximo na horizontal. Com [immortal], a
/// nave nunca morre (para medir se a fase termina).
double _autoplay(GameWorld w, {double maxSeconds = 400, bool immortal = true}) {
  const dt = 1 / 60;
  var t = 0.0;
  while (t < maxSeconds && w.phase != GamePhase.victory && w.phase != GamePhase.defeat) {
    if (immortal) w.player.invulnerable = 10;
    final targets = [...w.enemies.map((e) => e.x), if (w.boss != null) w.boss!.x];
    if (targets.isNotEmpty) {
      final p = w.player;
      targets.sort((a, b) => (a - p.x).abs().compareTo((b - p.x).abs()));
      w.movePlayer((targets.first - p.x).clamp(-4, 4), 0);
    }
    if (w.novaReady) w.triggerNova();
    w.update(dt);
    w.events.clear();
    t += dt;
  }
  return t;
}

void main() {
  group('fases', () {
    test('as 60 fases são geradas, com chefe a cada 5', () {
      for (var l = 1; l <= levelCount; l++) {
        final plan = buildLevel(l);
        expect(plan.waves, isNotEmpty, reason: 'fase $l');
        for (final w in plan.waves) {
          expect(w.enemyTotal, greaterThan(0), reason: 'fase $l');
        }
        expect(plan.boss != null, l % 5 == 0, reason: 'fase $l');
      }
    });

    test('geração é determinística', () {
      final a = buildLevel(23), b = buildLevel(23);
      expect(a.waves.length, b.waves.length);
      for (var i = 0; i < a.waves.length; i++) {
        expect(a.waves[i].kind, b.waves[i].kind);
        expect(a.waves[i].enemyTotal, b.waves[i].enemyTotal);
      }
    });

    test('a dificuldade cresce', () {
      expect(buildLevel(60).tuning.hpScale, greaterThan(buildLevel(1).tuning.hpScale));
      expect(buildLevel(60).tuning.aggression, greaterThan(buildLevel(1).tuning.aggression));
    });

    test('estrelas', () {
      expect(starsFor(livesLost: 0, revived: false), 3);
      expect(starsFor(livesLost: 1, revived: false), 2);
      expect(starsFor(livesLost: 2, revived: false), 1);
      expect(starsFor(livesLost: 0, revived: true), 1);
    });
  });

  group('trajetórias', () {
    test('caminho começa e termina nos pontos dados', () {
      final path = FlightPath([(0, 0), (100, 50), (200, 0)]);
      expect(path.at(0), (0.0, 0.0));
      expect(path.at(path.length + 10), (200.0, 0.0));
      expect(path.length, greaterThan(200));
    });
  });

  group('armas', () {
    test('mais potência nunca diminui o dano por segundo', () {
      for (final kind in WeaponKind.values) {
        var last = 0.0;
        for (var p = 1; p <= maxPower; p++) {
          final dps = approxDps(kind, p);
          expect(dps, greaterThanOrEqualTo(last * 0.98), reason: '$kind nível $p');
          last = dps;
        }
      }
    });

    test('custos de melhoria crescem e param no nível máximo', () {
      for (final s in ships) {
        var last = 0;
        for (var l = 1; l < maxShipLevel; l++) {
          final c = upgradeCost(s, l)!;
          expect(c, greaterThan(last));
          last = c;
        }
        expect(upgradeCost(s, maxShipLevel), isNull);
      }
    });
  });

  group('partida', () {
    test('a nave atira e os inimigos aparecem', () {
      final w = _world();
      for (var i = 0; i < 180; i++) {
        w.update(1 / 60);
      }
      expect(w.shots, isNotEmpty);
      expect(w.enemies, isNotEmpty);
    });

    test('a fase 1 pode ser vencida e dá estrelas', () {
      final w = _world();
      final t = _autoplay(w);
      expect(w.phase, GamePhase.victory, reason: 'terminou em ${t.toStringAsFixed(0)} s');
      expect(w.kills, greaterThan(10));
      expect(w.stars, 3);
    });

    test('fase de chefe: o chefe aparece e é derrotado', () {
      final w = _world(level: 5, shipLevel: 3);
      _autoplay(w);
      expect(w.bossDefeated, isTrue);
      expect(w.phase, GamePhase.victory);
    });

    test('todas as naves vencem uma fase de chefe', () {
      for (final s in ships) {
        final w = _world(level: 10, ship: s.id, shipLevel: 5);
        final t = _autoplay(w);
        expect(w.phase, GamePhase.victory, reason: '${s.id} em ${t.toStringAsFixed(0)} s');
      }
    });

    test('sem invencibilidade, ficar parado acaba em derrota e dá para continuar', () {
      final w = _world(level: 30);
      const dt = 1 / 60;
      for (var i = 0; i < 60 * 300 && w.phase != GamePhase.defeat; i++) {
        w.update(dt);
      }
      expect(w.phase, GamePhase.defeat);
      expect(w.player.lives, 0);
      w.revive();
      expect(w.phase, GamePhase.playing);
      expect(w.player.lives, 2);
      expect(w.stars, 1);
    });

    test('Nova limpa os tiros e fere os inimigos', () {
      final w = _world(level: 8);
      for (var i = 0; i < 60 * 6; i++) {
        w.update(1 / 60);
      }
      w.nova = 1;
      w.enemyShots.add(EnemyShot(100, 100, 0, 100, 4, 0));
      final before = w.enemies.where((e) => e.y > 0).map((e) => e.hp).fold(0.0, (a, b) => a + b);
      w.triggerNova();
      expect(w.enemyShots.every((s) => !s.alive), isTrue);
      final after = w.enemies.where((e) => e.alive && e.y > 0).map((e) => e.hp).fold(0.0, (a, b) => a + b);
      expect(after, lessThan(before));
      expect(w.nova, 0);
    });

    test('Infinito: avança ondas e tem chefes', () {
      final w = _world(mode: GameMode.endless, shipLevel: 8);
      var sawBoss = false;
      const dt = 1 / 60;
      for (var i = 0; i < 60 * 360 && w.phase != GamePhase.defeat; i++) {
        w.player.invulnerable = 10;
        if (w.boss != null) sawBoss = true;
        final p = w.player;
        final targetX = w.boss?.x ?? (w.enemies.isNotEmpty ? w.enemies.first.x : p.x);
        w.movePlayer((targetX - p.x).clamp(-4, 4), 0);
        if (w.novaReady) w.triggerNova();
        w.update(dt);
        w.events.clear();
      }
      expect(w.waveIndex, greaterThan(5));
      expect(sawBoss, isTrue);
    });

    test('Infinito: dificuldade continua subindo', () {
      expect(endlessDifficulty(40), greaterThan(endlessDifficulty(10)));
      expect(endlessBossAt(5), isTrue);
      expect(endlessBossAt(4), isFalse);
    });

    test('a nave não sai da tela', () {
      final w = _world();
      w.movePlayer(-5000, 5000);
      expect(w.player.x, greaterThanOrEqualTo(0));
      expect(w.player.y, lessThanOrEqualTo(w.height));
      w.movePlayer(9000, -9000);
      expect(w.player.x, lessThanOrEqualTo(worldWidth));
      expect(w.player.y, greaterThanOrEqualTo(0));
    });

    test('desempenho: um passo de simulação é rápido', () {
      final w = _world(level: 45, shipLevel: 12);
      final sw = Stopwatch()..start();
      var steps = 0;
      while (sw.elapsedMilliseconds < 400) {
        w.player.invulnerable = 10;
        w.update(1 / 60);
        w.events.clear();
        steps++;
      }
      final perStep = sw.elapsedMicroseconds / steps;
      // Bem abaixo dos 16,6 ms de um quadro a 60 Hz.
      expect(perStep, lessThan(4000));
    });
  });

  test('todos os inimigos e chefes têm definição', () {
    for (final k in EnemyKind.values) {
      expect(enemyDefs[k], isNotNull);
    }
    for (final k in BossKind.values) {
      expect(bossDefs[k], isNotNull);
    }
    expect(math.max(1, 2), 2);
  });
}
