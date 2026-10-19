import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../game/enemies.dart';
import '../game/rng.dart';
import '../game/weapons.dart';
import '../game/world.dart';
import 'sprites.dart';

/// Cores de fundo por setor da campanha (nebulosas).
const _sectorNebula = <(int, int)>[
  (0xFF38E1FF, 0xFFFF5CA8),
  (0xFFB99BFF, 0xFF3DFFB5),
  (0xFFFFC857, 0xFFFF5CA8),
  (0xFF3DFFB5, 0xFF38E1FF),
  (0xFFFF5CA8, 0xFFB99BFF),
  (0xFFFFC857, 0xFF38E1FF),
];

/// Camadas de estrelas (geradas uma vez, posições normalizadas).
class Starfield {
  Starfield() {
    final rng = Rng(2026);
    for (final layer in layers) {
      for (var i = 0; i < layer.count; i++) {
        layer.xs.add(rng.next());
        layer.ys.add(rng.next());
      }
    }
  }

  final layers = [
    _StarLayer(70, 14, 1.0, 0.35),
    _StarLayer(40, 34, 1.6, 0.55),
    _StarLayer(18, 80, 2.3, 0.85),
  ];
}

class _StarLayer {
  _StarLayer(this.count, this.speed, this.size, this.opacity);
  final int count;
  final double speed;
  final double size;
  final double opacity;
  final xs = <double>[];
  final ys = <double>[];
}

/// Inimigos são desenhados um pouco maiores que a área de colisão (fica mais justo para o jogador).
double _enemyScale(EnemyKind k) => (k == EnemyKind.crab || k == EnemyKind.elite) ? 1.0 : 1.2;

/// Desenha a partida inteira a cada quadro. O canvas é escalado para unidades do mundo.
class GamePainter extends CustomPainter {
  GamePainter({
    required this.world,
    required this.atlas,
    required this.stars,
    required this.sector,
    required this.shakeEnabled,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final GameWorld world;
  final SpriteAtlas atlas;
  final Starfield stars;
  final int sector;
  final bool shakeEnabled;

  final _xf = <ui.RSTransform>[];
  final _src = <Rect>[];
  final _colors = <Color>[];

  static final _imagePaint = Paint()..filterQuality = FilterQuality.medium;
  static final _addPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final w = world;
    final scale = size.width / worldWidth;
    canvas.save();
    canvas.scale(scale);
    if (shakeEnabled && w.shake > 0) {
      final t = w.time * 60;
      canvas.translate(math.sin(t * 1.7) * w.shake * 0.4, math.cos(t * 2.3) * w.shake * 0.4);
    }
    _background(canvas, w);
    _pickups(canvas, w);
    _enemies(canvas, w);
    _boss(canvas, w);
    _playerShots(canvas, w);
    _player(canvas, w);
    _enemyShots(canvas, w);
    _particles(canvas, w);
    canvas.restore();
    if (w.flash > 0) {
      canvas.drawRect(Offset.zero & size, Paint()..color = Color.fromRGBO(255, 255, 255, w.flash * 0.55));
    }
  }

  // ------------------------------------------------------------ fundo

  void _background(Canvas canvas, GameWorld w) {
    final h = w.height;
    final rect = Rect.fromLTWH(-20, -20, worldWidth + 40, h + 40);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
            Offset.zero, Offset(0, h), const [Color(0xFF0D1330), Color(0xFF080B18), Color(0xFF05070F)], [0, 0.55, 1]),
    );
    final (ca, cb) = _sectorNebula[sector % _sectorNebula.length];
    // Duas nebulosas que descem devagar.
    for (final (i, color) in [(0, ca), (1, cb)]) {
      final cycle = h * 1.8;
      final y = ((w.time * 9 + i * cycle / 2) % cycle) - h * 0.4;
      final x = i == 0 ? worldWidth * 0.2 : worldWidth * 0.85;
      final radius = worldWidth * (i == 0 ? 0.75 : 0.6);
      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()
          ..shader = ui.Gradient.radial(Offset(x, y), radius,
              [Color(color).withValues(alpha: 0.20), Color(color).withValues(alpha: 0.06), const Color(0x00000000)], [0, 0.45, 1]),
      );
    }
    // Planeta distante.
    final py = ((w.time * 5) % (h * 2.4)) - h * 0.5;
    final pc = Offset(worldWidth * 0.78, py);
    canvas.drawCircle(
      pc,
      46,
      Paint()
        ..shader = ui.Gradient.radial(pc.translate(-14, -14), 70,
            [Color(cb).withValues(alpha: 0.55), Color(ca).withValues(alpha: 0.18), const Color(0x00000000)], [0, 0.6, 1]),
    );
    // Estrelas em camadas (paralaxe).
    for (final layer in stars.layers) {
      final pts = Float32List(layer.count * 2);
      for (var i = 0; i < layer.count; i++) {
        pts[i * 2] = layer.xs[i] * worldWidth;
        pts[i * 2 + 1] = (layer.ys[i] * h + w.time * layer.speed) % h;
      }
      canvas.drawRawPoints(
        ui.PointMode.points,
        pts,
        Paint()
          ..color = Color.fromRGBO(220, 230, 255, layer.opacity)
          ..strokeWidth = layer.size
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  // ------------------------------------------------------------ lotes

  void _add(String key, double x, double y, {double scale = 1, double rotation = 0, Color? color}) {
    _xf.add(atlas.transform(key, x, y, scale: scale, rotation: rotation));
    _src.add(atlas.rect(key));
    if (color != null) _colors.add(color);
  }

  void _flush(Canvas canvas, {bool additive = false, BlendMode tint = BlendMode.modulate}) {
    if (_xf.isEmpty) return;
    canvas.drawAtlas(
      atlas.image,
      _xf,
      _src,
      _colors.isEmpty ? null : _colors,
      _colors.isEmpty ? null : tint,
      null,
      additive ? _addPaint : _imagePaint,
    );
    _xf.clear();
    _src.clear();
    _colors.clear();
  }

  // ------------------------------------------------------------ entidades

  void _pickups(Canvas canvas, GameWorld w) {
    for (final k in w.pickups) {
      _add('dot', k.x, k.y, scale: 1.4, color: const Color(0x55FFFFFF));
    }
    _flush(canvas, additive: true);
    for (final k in w.pickups) {
      final pulse = 1 + math.sin(k.age * 8) * 0.08;
      final spin = k.kind == PickupKind.coin ? 0.0 : math.sin(k.age * 3) * 0.25;
      _add(SpriteAtlas.pickupKeys[k.kind.index], k.x, k.y, scale: pulse, rotation: spin);
    }
    _flush(canvas);
  }

  void _enemies(Canvas canvas, GameWorld w) {
    for (final e in w.enemies) {
      final bob = math.sin(e.wobble * 4 + e.id) * 1.5;
      _add(SpriteAtlas.enemyKey(e.kind), e.x, e.y + bob, rotation: e.heading, scale: _enemyScale(e.kind));
    }
    _flush(canvas);
    for (final e in w.enemies) {
      if (e.flash <= 0) continue;
      final bob = math.sin(e.wobble * 4 + e.id) * 1.5;
      _add(SpriteAtlas.enemyKey(e.kind, white: true), e.x, e.y + bob,
          rotation: e.heading, scale: _enemyScale(e.kind), color: Color.fromRGBO(255, 255, 255, (e.flash / 0.08).clamp(0, 1) * 0.85));
    }
    _flush(canvas);
    // Barrinha de vida dos inimigos fortes já atingidos.
    final bar = Paint();
    for (final e in w.enemies) {
      if (e.hp >= e.maxHp || (e.kind != EnemyKind.elite && e.kind != EnemyKind.crab)) continue;
      final r = e.def.radius;
      final top = e.y - r - 8;
      canvas.drawRect(Rect.fromLTWH(e.x - r, top, r * 2, 3), bar..color = const Color(0x66000000));
      canvas.drawRect(Rect.fromLTWH(e.x - r, top, r * 2 * (e.hp / e.maxHp).clamp(0, 1), 3),
          bar..color = Color(e.def.color));
    }
  }

  void _boss(Canvas canvas, GameWorld w) {
    final b = w.boss;
    if (b == null) return;
    _add('dot', b.x, b.y, scale: 6, color: Color(b.def.color).withValues(alpha: 0.35));
    _flush(canvas, additive: true);
    _add(SpriteAtlas.bossKey(b.def.kind), b.x, b.y);
    _flush(canvas);
    if (b.flash > 0) {
      _add(SpriteAtlas.bossKey(b.def.kind, white: true), b.x, b.y, color: const Color(0x99FFFFFF));
      _flush(canvas);
    }
    // Brilho do núcleo pulsando mais rápido conforme a fase.
    final pulse = 0.5 + 0.5 * math.sin(b.time * (4 + b.phase * 3));
    _add('dot', b.x, b.y + b.def.ry * 0.05, scale: 1.2 + pulse * 0.6, color: Color(b.def.color).withValues(alpha: 0.8));
    _flush(canvas, additive: true);
  }

  void _playerShots(Canvas canvas, GameWorld w) {
    for (final s in w.shots) {
      final key = s.fromDrone ? 'shot_drone' : SpriteAtlas.shotKey(_kindOf(s));
      final rot = math.atan2(s.vx, -s.vy);
      final scale = s.spec.splash > 0 ? s.spec.radius / 10 : 1.0;
      _add(key, s.x, s.y, rotation: rot, scale: scale);
    }
    _flush(canvas, additive: true);
  }

  WeaponKind _kindOf(PlayerShot s) {
    if (s.spec.homing) return WeaponKind.homing;
    if (s.spec.splash > 0) return WeaponKind.plasma;
    if (s.spec.wave != 0) return WeaponKind.wave;
    return world.config.ship.weapon == WeaponKind.homing ? WeaponKind.vulcan : world.config.ship.weapon;
  }

  void _player(Canvas canvas, GameWorld w) {
    final p = w.player;
    if (!p.alive) return;
    // Pisca enquanto está invulnerável depois de renascer.
    if (p.invulnerable > 0 && p.invulnerable < 50 && (w.time * 14).floor().isEven) return;
    final accent = Color(w.config.ship.accent);
    final flicker = 0.85 + 0.3 * math.sin(w.time * 50) * math.sin(w.time * 31);
    _add('dot', p.x, p.y + 22, scale: 1.3, color: accent.withValues(alpha: 0.6));
    _add('flame', p.x - 7, p.y + 16, scale: 0.55 * flicker, color: accent);
    _add('flame', p.x + 7, p.y + 16, scale: 0.55 * flicker, color: accent);
    _flush(canvas, additive: true);

    if (p.drones > 0) {
      final fade = p.drones < 2 ? ((w.time * 10).floor().isEven ? 1.0 : 0.3) : 1.0;
      for (final side in const [-1.0, 1.0]) {
        _add('drone', p.x + side * 34, p.y + 4 + math.sin(w.time * 5 + side) * 3,
            color: Color.fromRGBO(255, 255, 255, fade));
      }
      _flush(canvas);
    }
    _add(SpriteAtlas.shipKey(w.config.ship.id), p.x, p.y, rotation: p.bank * 0.12);
    _flush(canvas);

    if (p.shield > 0) {
      final alpha = p.shield < 2 ? ((w.time * 10).floor().isEven ? 0.7 : 0.25) : 0.7;
      canvas.drawCircle(
        Offset(p.x, p.y),
        32,
        Paint()
          ..shader = ui.Gradient.radial(Offset(p.x, p.y), 32, [
            const Color(0x0038E1FF),
            Color.fromRGBO(56, 225, 255, alpha * 0.25),
            Color.fromRGBO(56, 225, 255, alpha),
          ], [0, 0.75, 1]),
      );
    }
    // Núcleo de colisão visível (padrão dos jogos de tiro: mostra onde a nave pode ser atingida).
    canvas.drawCircle(Offset(p.x, p.y + 2), 3.2, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
        Offset(p.x, p.y + 2),
        4.4,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
  }

  void _enemyShots(Canvas canvas, GameWorld w) {
    for (final s in w.enemyShots) {
      final rot = s.style == 1 ? math.atan2(-s.vx, s.vy) : 0.0;
      _add(SpriteAtlas.enemyShotKeys[s.style], s.x, s.y, rotation: rot);
    }
    _flush(canvas);
  }

  void _particles(Canvas canvas, GameWorld w) {
    for (final p in w.particles) {
      final t = (p.life / p.maxLife).clamp(0.0, 1.0);
      final c = Color(p.color);
      switch (p.kind) {
        case 0:
          _add('dot', p.x, p.y, scale: p.size / 6 * (0.5 + t * 0.5), color: c.withValues(alpha: t));
        case 1:
          _add('dot', p.x, p.y, scale: p.size / 16 * (1.4 - t * 0.6), color: c.withValues(alpha: t * 0.9));
        case 2:
          _add('ring', p.x, p.y, scale: p.size / 68 * (1.15 - t), color: c.withValues(alpha: t));
        default:
          _add('dot', p.x, p.y, scale: p.size / 16 * (1.6 - t * 0.6), color: c.withValues(alpha: t * 0.25));
      }
    }
    _flush(canvas, additive: true);
  }

  @override
  bool shouldRepaint(GamePainter old) => old.world != world || old.atlas != atlas;
}
