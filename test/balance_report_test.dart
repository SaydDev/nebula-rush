@Tags(['report'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_rush/game/ships.dart';
import 'package:nebula_rush/game/world.dart';

/// Relatório de balanceamento (não é um teste de aprovação): quanto tempo uma fase leva com
/// um piloto automático invencível, na nave e no nível de melhoria esperados naquele ponto.
///   flutter test --tags report
void main() {
  test('tempo por fase', () {
    for (final level in [1, 3, 5, 8, 10, 15, 20, 25, 30, 40, 50, 55, 60]) {
      final shipLevel = (1 + level / 5).floor().clamp(1, maxShipLevel);
      final ship = level < 10 ? 'falcon' : (level < 25 ? 'blade' : (level < 40 ? 'comet' : 'phoenix'));
      final w = GameWorld(GameConfig(
          mode: GameMode.campaign, level: level, ship: shipById(ship), shipLevel: shipLevel, worldHeight: 720));
      var t = 0.0;
      while (t < 900 && w.phase != GamePhase.victory) {
        w.player.invulnerable = 10;
        final targetX = w.boss?.x ?? (w.enemies.isNotEmpty ? w.enemies.first.x : w.player.x);
        w.movePlayer((targetX - w.player.x).clamp(-4, 4), 0);
        w.update(1 / 60);
        w.events.clear();
        t += 1 / 60;
      }
      // ignore: avoid_print
      print('fase $level ($ship nv $shipLevel): ${t.toStringAsFixed(0)} s, ${w.kills} abates, '
          '${w.coins} moedas, potência ${w.player.power}');
    }
  });
}
