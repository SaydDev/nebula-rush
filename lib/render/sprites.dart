import 'dart:math' as math;
import 'dart:ui';

import '../game/enemies.dart';
import '../game/ships.dart';
import '../game/weapons.dart';
import 'art.dart';

/// Atlas de sprites gerado na hora a partir dos desenhos vetoriais de [Art]. Uma única
/// imagem permite desenhar centenas de tiros e partículas com poucas chamadas (drawAtlas).
class SpriteAtlas {
  SpriteAtlas._(this.image, this._rects, this._centers, this.resolution);

  final Image image;
  final Map<String, Rect> _rects;
  final Map<String, Offset> _centers;

  /// Pixels do atlas por unidade do mundo.
  final double resolution;

  Rect rect(String key) => _rects[key]!;

  /// Origem do desenho (0, 0) dentro do retângulo do sprite, em pixels.
  Offset center(String key) => _centers[key]!;

  /// Transformação para desenhar [key] em (x, y) do mundo com escala e rotação.
  RSTransform transform(String key, double x, double y, {double scale = 1, double rotation = 0}) {
    final c = _centers[key]!;
    return RSTransform.fromComponents(
      rotation: rotation,
      scale: scale / resolution,
      anchorX: c.dx,
      anchorY: c.dy,
      translateX: x,
      translateY: y,
    );
  }

  static String shipKey(String id) => 'ship_$id';
  static String enemyKey(EnemyKind k, {bool white = false}) => 'enemy_${k.name}${white ? '_w' : ''}';
  static String bossKey(BossKind k, {bool white = false}) => 'boss_${k.name}${white ? '_w' : ''}';
  static String shotKey(WeaponKind k) => 'shot_${k.name}';
  static const pickupKeys = ['pickup_0', 'pickup_1', 'pickup_2', 'pickup_3'];
  static const enemyShotKeys = ['eshot_0', 'eshot_1', 'eshot_2'];

  static Future<SpriteAtlas> build(double resolution) async {
    final res = resolution.clamp(1.0, 3.5);
    final entries = <_Entry>[
      for (final s in ships) _Entry(shipKey(s.id), const Rect.fromLTRB(-34, -34, 34, 30), (c) => Art.ship(c, s)),
      for (final k in EnemyKind.values) ...[
        _Entry(enemyKey(k), _enemyBounds(k), (c) => Art.enemy(c, k)),
        _Entry(enemyKey(k, white: true), _enemyBounds(k), (c) => Art.enemy(c, k, silhouette: true)),
      ],
      for (final k in BossKind.values) ...[
        _Entry(bossKey(k), Art.bossBounds(k), (c) => Art.boss(c, k)),
        _Entry(bossKey(k, white: true), Art.bossBounds(k), (c) => Art.boss(c, k, silhouette: true)),
      ],
      for (var i = 0; i < 4; i++) _Entry(pickupKeys[i], const Rect.fromLTRB(-20, -20, 20, 20), (c) => Art.pickup(c, i)),
      _Entry('drone', const Rect.fromLTRB(-14, -14, 14, 14), Art.drone),
      _Entry('flame', const Rect.fromLTRB(-12, -4, 12, 40), (c) => Art.flame(c, 32, const Color(0xFFFFFFFF))),
      _Entry(shotKey(WeaponKind.vulcan), const Rect.fromLTRB(-8, -14, 8, 14),
          (c) => Art.bolt(c, const Color(0xFF38E1FF), 5, 16)),
      _Entry(shotKey(WeaponKind.laser), const Rect.fromLTRB(-7, -19, 7, 19),
          (c) => Art.bolt(c, const Color(0xFFFF5CA8), 3.5, 28)),
      _Entry(shotKey(WeaponKind.spread), const Rect.fromLTRB(-10, -10, 10, 10),
          (c) => Art.orb(c, const Color(0xFF3DFFB5), 4.5)),
      _Entry(shotKey(WeaponKind.homing), const Rect.fromLTRB(-8, -12, 8, 14),
          (c) => Art.missile(c, const Color(0xFFFFC857))),
      _Entry(shotKey(WeaponKind.plasma), const Rect.fromLTRB(-20, -20, 20, 20),
          (c) => Art.orb(c, const Color(0xFFB99BFF), 10)),
      _Entry(shotKey(WeaponKind.wave), const Rect.fromLTRB(-10, -10, 10, 10),
          (c) => Art.orb(c, const Color(0xFFFF7A59), 4.5)),
      _Entry('shot_drone', const Rect.fromLTRB(-7, -11, 7, 11), (c) => Art.bolt(c, const Color(0xFFB99BFF), 4, 12)),
      _Entry('eshot_0', const Rect.fromLTRB(-11, -11, 11, 11), (c) => Art.orb(c, const Color(0xFFFF5C7A), 4.8)),
      _Entry('eshot_1', const Rect.fromLTRB(-8, -12, 8, 12), (c) => Art.bolt(c, const Color(0xFFFFC857), 5, 14)),
      _Entry('eshot_2', const Rect.fromLTRB(-15, -15, 15, 15), (c) => Art.orb(c, const Color(0xFFB99BFF), 7)),
      _Entry('dot', const Rect.fromLTRB(-16, -16, 16, 16), (c) => Art.softDot(c, 16)),
      _Entry('ring', const Rect.fromLTRB(-34, -34, 34, 34), (c) => Art.ring(c, 34)),
    ];

    // Empacotamento em prateleiras.
    const maxWidth = 2048.0;
    const pad = 2.0;
    var x = 0.0, y = 0.0, shelf = 0.0;
    final rects = <String, Rect>{};
    final centers = <String, Offset>{};
    for (final e in entries) {
      final w = (e.bounds.width * res).ceilToDouble() + pad * 2;
      final h = (e.bounds.height * res).ceilToDouble() + pad * 2;
      if (x + w > maxWidth) {
        x = 0;
        y += shelf;
        shelf = 0;
      }
      rects[e.key] = Rect.fromLTWH(x, y, w, h);
      centers[e.key] = Offset(pad - e.bounds.left * res, pad - e.bounds.top * res);
      x += w;
      shelf = math.max(shelf, h);
    }
    final height = (y + shelf).ceil();

    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final e in entries) {
      final r = rects[e.key]!;
      final c = centers[e.key]!;
      canvas.save();
      canvas.clipRect(r);
      canvas.translate(r.left + c.dx, r.top + c.dy);
      canvas.scale(res);
      e.draw(canvas);
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage(maxWidth.toInt(), height);
    return SpriteAtlas._(image, rects, centers, res);
  }

  static Rect _enemyBounds(EnemyKind k) {
    final r = enemyDefs[k]!.radius;
    return Rect.fromLTRB(-r * 1.6, -r * 1.6, r * 1.6, r * 1.6);
  }

  void dispose() => image.dispose();
}

class _Entry {
  _Entry(this.key, this.bounds, this.draw);
  final String key;
  final Rect bounds;
  final void Function(Canvas) draw;
}
