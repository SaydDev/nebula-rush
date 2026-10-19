import 'dart:math' as math;
import 'dart:ui';

import '../game/enemies.dart';
import '../game/ships.dart';

/// Desenhos vetoriais do jogo, em estilo neon. Usados para montar o atlas de sprites da
/// partida e, direto, nas telas (hangar, início) — o mesmo desenho nos dois lugares.
/// Todas as funções desenham centradas na origem, em unidades do mundo.
abstract final class Art {
  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _glow(Color c, double blur) => Paint()
    ..color = c
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur);

  static Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static Path _poly(List<double> xy, {bool mirror = true}) {
    // Pontos do lado direito (x ≥ 0) de cima para baixo; espelha para fechar o casco.
    final path = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    if (mirror) {
      for (var i = xy.length - 2; i >= 0; i -= 2) {
        if (xy[i] == 0) continue;
        path.lineTo(-xy[i], xy[i + 1]);
      }
    }
    return path..close();
  }

  static Paint _bodyGradient(Rect bounds, Color top, Color bottom) => Paint()
    ..shader = Gradient.linear(bounds.topCenter, bounds.bottomCenter, [top, bottom]);

  // ------------------------------------------------------------ nave do jogador

  static Path shipHull(HullShape hull) => switch (hull) {
        HullShape.falcon => _poly([0, -27, 7, -12, 11, -4, 27, 9, 26, 16, 10, 13, 7, 21, 0, 18]),
        HullShape.blade => _poly([0, -30, 4, -14, 6, -2, 22, -12, 24, -6, 9, 10, 9, 22, 0, 16]),
        HullShape.storm => _poly([0, -24, 6, -14, 13, -14, 15, -2, 28, 6, 28, 15, 14, 14, 9, 22, 0, 18]),
        HullShape.comet => _poly([0, -26, 8, -16, 10, -6, 20, -8, 25, 2, 22, 16, 12, 12, 7, 21, 0, 17]),
        HullShape.titan => _poly([0, -25, 9, -20, 12, -8, 20, -10, 28, 0, 28, 18, 16, 16, 11, 23, 0, 19]),
        HullShape.phoenix => _poly([0, -28, 6, -14, 14, -10, 28, -16, 24, -2, 29, 6, 18, 12, 8, 22, 0, 16]),
      };

  /// Nave do jogador apontando para cima, com ~60 unidades de largura.
  static void ship(Canvas canvas, ShipDef def, {bool silhouette = false}) {
    final primary = Color(def.primary), secondary = Color(def.secondary), accent = Color(def.accent);
    final hull = shipHull(def.hull);
    final bounds = hull.getBounds();
    if (silhouette) {
      canvas.drawPath(hull, _fill(const Color(0xFFFFFFFF)));
      return;
    }
    canvas.drawPath(hull, _glow(primary.withValues(alpha: 0.55), 7));
    canvas.drawPath(hull, _bodyGradient(bounds, const Color(0xFF1B2547), const Color(0xFF0B1022)));
    // Painéis coloridos nas asas.
    canvas.save();
    canvas.clipPath(hull);
    final wing = Paint()
      ..shader = Gradient.linear(Offset(0, bounds.top), Offset(0, bounds.bottom),
          [primary.withValues(alpha: 0.95), secondary.withValues(alpha: 0.85)]);
    canvas.drawPath(
      Path()
        ..moveTo(-30, 2)
        ..lineTo(-6, -6)
        ..lineTo(-6, 14)
        ..lineTo(-30, 20)
        ..close()
        ..moveTo(30, 2)
        ..lineTo(6, -6)
        ..lineTo(6, 14)
        ..lineTo(30, 20)
        ..close(),
      wing,
    );
    canvas.drawRect(const Rect.fromLTRB(-2, -30, 2, 20), _fill(primary.withValues(alpha: 0.5)));
    canvas.restore();
    canvas.drawPath(hull, _stroke(primary, 1.6));
    // Cabine.
    final cockpit = Path()
      ..moveTo(0, -17)
      ..quadraticBezierTo(5, -9, 4, -1)
      ..lineTo(-4, -1)
      ..quadraticBezierTo(-5, -9, 0, -17)
      ..close();
    canvas.drawPath(cockpit, _glow(accent, 3));
    canvas.drawPath(
        cockpit,
        Paint()
          ..shader = Gradient.linear(const Offset(0, -17), const Offset(0, -1), [const Color(0xFFFFFFFF), accent]));
    // Luzes nas pontas das asas.
    for (final side in const [-1.0, 1.0]) {
      final tip = Offset(side * (bounds.right - 3), bounds.bottom - 9);
      canvas.drawCircle(tip, 3.2, _glow(accent, 3));
      canvas.drawCircle(tip, 1.6, _fill(const Color(0xFFFFFFFF)));
    }
  }

  /// Chama do motor (desenhada à parte para tremular). Base em (0, 0), cresce para baixo.
  static void flame(Canvas canvas, double length, Color color) {
    final path = Path()
      ..moveTo(-6, 0)
      ..quadraticBezierTo(-4, length * 0.5, 0, length)
      ..quadraticBezierTo(4, length * 0.5, 6, 0)
      ..close();
    canvas.drawPath(path, _glow(color.withValues(alpha: 0.8), 5));
    canvas.drawPath(
        path,
        Paint()
          ..shader = Gradient.linear(Offset.zero, Offset(0, length),
              [const Color(0xFFFFFFFF), color, color.withValues(alpha: 0)], [0, 0.35, 1]));
  }

  // ------------------------------------------------------------ inimigos (apontam para baixo)

  static void enemy(Canvas canvas, EnemyKind kind, {bool silhouette = false}) {
    final def = enemyDefs[kind]!;
    final c = Color(def.color);
    final r = def.radius;
    final body = _enemyBody(kind, r);
    if (silhouette) {
      canvas.drawPath(body, _fill(const Color(0xFFFFFFFF)));
      return;
    }
    canvas.drawPath(body, _glow(c.withValues(alpha: 0.6), 6));
    final bounds = body.getBounds();
    canvas.drawPath(body, _bodyGradient(bounds, Color.lerp(c, const Color(0xFF0B1022), 0.55)!, const Color(0xFF0E1428)));
    canvas.save();
    canvas.clipPath(body);
    canvas.drawCircle(Offset(0, -r * 0.4), r * 0.9, _fill(c.withValues(alpha: 0.35)));
    canvas.restore();
    canvas.drawPath(body, _stroke(c, 1.5));
    _enemyDetails(canvas, kind, r, c);
  }

  static Path _enemyBody(EnemyKind kind, double r) {
    switch (kind) {
      case EnemyKind.scout:
        return Path()
          ..addOval(Rect.fromCenter(center: Offset.zero, width: r * 1.5, height: r * 1.7))
          ..addPath(_poly([0, -r * 0.2, r * 1.1, -r * 0.6, r * 1.25, r * 0.1, r * 0.4, r * 0.3, 0, r * 0.2]), Offset.zero);
      case EnemyKind.wasp:
        return _poly([0, -r, r * 0.45, -r * 0.7, r * 1.15, -r * 0.95, r * 0.95, -r * 0.1, r * 0.4, r * 0.25, r * 0.2, r * 0.75, 0, r * 1.15]);
      case EnemyKind.crab:
        return _poly([0, -r * 0.7, r * 0.6, -r * 0.75, r * 1.1, -r * 0.2, r * 1.2, r * 0.5, r * 0.85, r * 0.95, r * 0.75, r * 0.4, r * 0.35, r * 0.55, 0, r * 0.45]);
      case EnemyKind.eye:
        final p = Path();
        for (var i = 0; i < 16; i++) {
          final a = i * math.pi / 8;
          final rr = i.isEven ? r * 1.05 : r * 0.78;
          final pt = Offset(math.sin(a) * rr, math.cos(a) * rr);
          i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
        }
        return p..close();
      case EnemyKind.dart:
        return _poly([0, r * 1.2, r * 0.75, -r * 0.8, r * 0.25, -r * 0.45, 0, -r * 0.9]);
      case EnemyKind.elite:
        return _poly([0, -r, r * 0.6, -r * 0.85, r * 1.15, -r * 0.3, r * 1.15, r * 0.35, r * 0.6, r * 0.85, r * 0.2, r * 0.7, 0, r]);
    }
  }

  static void _enemyDetails(Canvas canvas, EnemyKind kind, double r, Color c) {
    const white = Color(0xFFFFFFFF);
    switch (kind) {
      case EnemyKind.scout:
        canvas.drawCircle(Offset(0, r * 0.15), r * 0.32, _glow(c, 3));
        canvas.drawCircle(Offset(0, r * 0.15), r * 0.2, _fill(white));
      case EnemyKind.wasp:
        for (final s in const [-1.0, 1.0]) {
          canvas.drawCircle(Offset(s * r * 0.28, -r * 0.2), r * 0.17, _fill(white));
          canvas.drawCircle(Offset(s * r * 0.28, -r * 0.15), r * 0.08, _fill(const Color(0xFF0B1022)));
        }
      case EnemyKind.crab:
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -r * 0.1), width: r * 0.9, height: r * 0.3),
                Radius.circular(r * 0.15)),
            _glow(c, 3));
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -r * 0.1), width: r * 0.8, height: r * 0.18),
                Radius.circular(r * 0.09)),
            _fill(white));
      case EnemyKind.eye:
        canvas.drawCircle(Offset.zero, r * 0.55, _fill(white));
        canvas.drawCircle(Offset(0, r * 0.12), r * 0.3, _fill(c));
        canvas.drawCircle(Offset(0, r * 0.12), r * 0.14, _fill(const Color(0xFF0B1022)));
      case EnemyKind.dart:
        canvas.drawCircle(Offset(0, -r * 0.1), r * 0.22, _glow(white, 2));
      case EnemyKind.elite:
        canvas.drawCircle(Offset.zero, r * 0.42, _glow(c, 6));
        canvas.drawCircle(Offset.zero, r * 0.3, _fill(white));
        canvas.drawCircle(Offset.zero, r * 0.62, _stroke(c.withValues(alpha: 0.8), 1.2));
        for (var i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawCircle(Offset(math.sin(a) * r * 0.8, math.cos(a) * r * 0.8), 1.8, _fill(white));
        }
    }
  }

  // ------------------------------------------------------------ chefes

  static Rect bossBounds(BossKind kind) {
    final def = bossDefs[kind]!;
    return Rect.fromCenter(center: Offset.zero, width: def.rx * 2 + 40, height: def.ry * 2 + 50);
  }

  static void boss(Canvas canvas, BossKind kind, {bool silhouette = false}) {
    final def = bossDefs[kind]!;
    final c = Color(def.color);
    final rx = def.rx, ry = def.ry;
    final Path body;
    switch (kind) {
      case BossKind.warden:
        body = _poly([0, -ry, rx * 0.45, -ry * 0.95, rx * 0.8, -ry * 0.5, rx * 1.15, -ry * 0.1, rx * 1.05, ry * 0.6, rx * 0.7, ry * 0.35, rx * 0.55, ry * 1.1, rx * 0.25, ry * 0.7, 0, ry * 0.95]);
      case BossKind.manta:
        body = _poly([0, -ry * 1.1, rx * 0.35, -ry * 0.9, rx * 1.2, -ry * 0.2, rx * 1.05, ry * 0.25, rx * 0.5, ry * 0.4, rx * 0.25, ry * 1.2, 0, ry * 0.8]);
      case BossKind.hydra:
        body = _poly([0, -ry * 0.9, rx * 0.4, -ry, rx * 0.75, -ry * 0.6, rx * 1.1, -ry * 0.3, rx * 0.95, ry * 0.5, rx * 0.75, ry * 1.15, rx * 0.5, ry * 0.55, rx * 0.15, ry * 0.65, 0, ry * 1.25]);
      case BossKind.overlord:
        body = _poly([0, -ry * 1.1, rx * 0.25, -ry * 0.8, rx * 0.5, -ry * 1.1, rx * 0.7, -ry * 0.6, rx * 1.15, -ry * 0.75, rx * 1.1, ry * 0.3, rx * 0.8, ry * 0.9, rx * 0.4, ry * 0.7, 0, ry * 1.1]);
    }
    if (silhouette) {
      canvas.drawPath(body, _fill(const Color(0xFFFFFFFF)));
      return;
    }
    final bounds = body.getBounds();
    canvas.drawPath(body, _glow(c.withValues(alpha: 0.55), 12));
    canvas.drawPath(body, _bodyGradient(bounds, Color.lerp(c, const Color(0xFF0B1022), 0.6)!, const Color(0xFF0B1022)));
    canvas.save();
    canvas.clipPath(body);
    // Placas de blindagem.
    final plate = _stroke(c.withValues(alpha: 0.35), 1.2);
    for (var i = 1; i < 5; i++) {
      canvas.drawLine(Offset(-rx * 1.2, -ry + i * ry * 0.45), Offset(rx * 1.2, -ry + i * ry * 0.45 + 8), plate);
    }
    canvas.drawCircle(Offset(0, -ry * 0.3), rx * 0.7, _fill(c.withValues(alpha: 0.18)));
    canvas.restore();
    canvas.drawPath(body, _stroke(c, 2.2));
    // Núcleo e canhões.
    const white = Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(0, ry * 0.05), ry * 0.42, _glow(c, 8));
    canvas.drawCircle(Offset(0, ry * 0.05), ry * 0.3, _fill(white));
    canvas.drawCircle(Offset(0, ry * 0.05), ry * 0.18, _fill(c));
    final guns = switch (kind) {
      BossKind.warden => const [-0.55, 0.55],
      BossKind.manta => const [-0.8, -0.4, 0.4, 0.8],
      BossKind.hydra => const [-0.7, 0.0, 0.7],
      BossKind.overlord => const [-0.75, -0.35, 0.35, 0.75],
    };
    for (final g in guns) {
      final o = Offset(g * rx, ry * (kind == BossKind.hydra && g == 0 ? 0.9 : 0.55));
      canvas.drawCircle(o, 5.5, _glow(c, 4));
      canvas.drawCircle(o, 3, _fill(white));
    }
  }

  // ------------------------------------------------------------ coletáveis

  static void pickup(Canvas canvas, int kind) {
    const white = Color(0xFFFFFFFF);
    switch (kind) {
      case 0: // energia (potência)
        const c = Color(0xFFFF5CA8);
        final hex = Path();
        for (var i = 0; i < 6; i++) {
          final a = math.pi / 6 + i * math.pi / 3;
          final p = Offset(math.cos(a) * 13, math.sin(a) * 13);
          i == 0 ? hex.moveTo(p.dx, p.dy) : hex.lineTo(p.dx, p.dy);
        }
        hex.close();
        canvas.drawPath(hex, _glow(c, 6));
        canvas.drawPath(hex, _fill(const Color(0xFF2A0F25)));
        canvas.drawPath(hex, _stroke(c, 2));
        final bolt = _poly([2, -8, -5, 1, 0, 1, -2, 8, 5, -1, 0, -1], mirror: false);
        canvas.drawPath(bolt, _fill(white));
      case 1: // moeda
        const c = Color(0xFFFFC857);
        canvas.drawCircle(Offset.zero, 9, _glow(c, 4));
        canvas.drawCircle(Offset.zero, 8, _fill(c));
        canvas.drawCircle(Offset.zero, 5.5, _stroke(const Color(0xFFFFF1C9), 1.4));
        canvas.drawCircle(const Offset(-2.5, -2.5), 1.6, _fill(white));
      case 2: // escudo
        const c = Color(0xFF38E1FF);
        canvas.drawCircle(Offset.zero, 13, _glow(c, 6));
        canvas.drawCircle(Offset.zero, 12, _fill(const Color(0xFF0B2533)));
        canvas.drawCircle(Offset.zero, 12, _stroke(c, 2));
        final shield = Path()
          ..moveTo(0, -7)
          ..lineTo(6, -4)
          ..quadraticBezierTo(6, 4, 0, 8)
          ..quadraticBezierTo(-6, 4, -6, -4)
          ..close();
        canvas.drawPath(shield, _fill(white));
      default: // drones
        const c = Color(0xFFB99BFF);
        canvas.drawCircle(Offset.zero, 13, _glow(c, 6));
        canvas.drawCircle(Offset.zero, 12, _fill(const Color(0xFF1C1238)));
        canvas.drawCircle(Offset.zero, 12, _stroke(c, 2));
        canvas.drawCircle(const Offset(-4, 1), 3, _fill(white));
        canvas.drawCircle(const Offset(4, 1), 3, _fill(white));
        canvas.drawLine(const Offset(0, -6), const Offset(0, 6), _stroke(c, 1.5));
    }
  }

  /// Drone de apoio (nave pequena).
  static void drone(Canvas canvas) {
    const c = Color(0xFFB99BFF);
    final p = _poly([0, -10, 5, -2, 9, 6, 3, 5, 0, 8]);
    canvas.drawPath(p, _glow(c, 4));
    canvas.drawPath(p, _fill(const Color(0xFF1C1238)));
    canvas.drawPath(p, _stroke(c, 1.4));
    canvas.drawCircle(const Offset(0, -1), 2, _fill(const Color(0xFFFFFFFF)));
  }

  // ------------------------------------------------------------ projéteis

  /// Projétil vertical (cápsula) com núcleo branco e halo colorido.
  static void bolt(Canvas canvas, Color c, double w, double h) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(w / 2));
    canvas.drawRRect(r.inflate(2), _glow(c, 3));
    canvas.drawRRect(r, _fill(c));
    canvas.drawRRect(r.deflate(w * 0.28), _fill(const Color(0xFFFFFFFF)));
  }

  static void orb(Canvas canvas, Color c, double radius) {
    canvas.drawCircle(Offset.zero, radius * 1.4, _glow(c, radius * 0.6));
    canvas.drawCircle(Offset.zero, radius, _fill(c));
    canvas.drawCircle(Offset.zero, radius * 0.55, _fill(const Color(0xFFFFFFFF)));
  }

  static void missile(Canvas canvas, Color c) {
    final p = _poly([0, -7, 2.5, -3, 2.5, 6, 0, 4]);
    canvas.drawPath(p, _glow(c, 3));
    canvas.drawPath(p, _fill(const Color(0xFFFFFFFF)));
    canvas.drawCircle(const Offset(0, 7), 2.5, _glow(c, 2));
  }

  /// Ponto branco suave (tingido na hora do desenho).
  static void softDot(Canvas canvas, double radius) {
    canvas.drawCircle(
        Offset.zero,
        radius,
        Paint()
          ..shader = Gradient.radial(Offset.zero, radius,
              [const Color(0xFFFFFFFF), const Color(0x66FFFFFF), const Color(0x00FFFFFF)], [0, 0.35, 1]));
  }

  static void ring(Canvas canvas, double radius) {
    canvas.drawCircle(Offset.zero, radius * 0.9, _glow(const Color(0xFFFFFFFF), radius * 0.06));
    canvas.drawCircle(Offset.zero, radius * 0.9, _stroke(const Color(0xFFFFFFFF), radius * 0.05));
  }

  // ------------------------------------------------------------ marca

  /// Símbolo do Nebula Rush: nave neon (ciano → violeta → rosa) saindo de um anel de nebulosa.
  /// O app e o ícone usam este mesmo desenho. Centrado na origem, cabe em 200 × 200.
  static void brandMark(Canvas canvas) {
    const cyan = Color(0xFF38E1FF), pink = Color(0xFFFF5CA8), violet = Color(0xFFB99BFF), gold = Color(0xFFFFC857);
    // Anel de nebulosa.
    final ringRect = Rect.fromCenter(center: const Offset(0, 6), width: 176, height: 176);
    canvas.drawCircle(
        const Offset(0, 6),
        96,
        Paint()
          ..shader = Gradient.radial(const Offset(0, 6), 96,
              [violet.withValues(alpha: 0.28), pink.withValues(alpha: 0.10), const Color(0x00000000)], [0, 0.6, 1]));
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..shader = Gradient.sweep(const Offset(0, 6), [cyan, violet, pink, cyan], [0, 0.4, 0.75, 1]);
    canvas.drawArc(ringRect, -math.pi * 0.15, math.pi * 1.55, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = violet.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    canvas.drawArc(ringRect, -math.pi * 0.15, math.pi * 1.55, false, ringPaint);
    // Estrelas.
    for (final (x, y, r, c) in const [
      (-70.0, -62.0, 3.5, cyan),
      (72.0, -40.0, 2.5, gold),
      (60.0, 70.0, 3.0, pink),
      (-58.0, 64.0, 2.2, violet),
    ]) {
      canvas.drawCircle(Offset(x, y), r * 2.4, _glow(c.withValues(alpha: 0.6), r * 1.5));
      canvas.drawCircle(Offset(x, y), r, _fill(const Color(0xFFFFFFFF)));
    }
    // Rastro do motor.
    canvas.save();
    canvas.translate(0, 44);
    flame(canvas, 70, pink);
    canvas.restore();
    // Nave.
    canvas.save();
    canvas.scale(2.35);
    canvas.translate(0, -2);
    final hull = shipHull(HullShape.falcon);
    canvas.drawPath(hull, _glow(cyan.withValues(alpha: 0.7), 6));
    canvas.drawPath(
        hull,
        Paint()
          ..shader = Gradient.linear(const Offset(0, -27), const Offset(0, 21), [cyan, violet, pink], [0, 0.55, 1]));
    canvas.drawPath(hull, _stroke(const Color(0xFFFFFFFF).withValues(alpha: 0.85), 0.9));
    final cockpit = Path()
      ..moveTo(0, -17)
      ..quadraticBezierTo(5, -9, 4, -1)
      ..lineTo(-4, -1)
      ..quadraticBezierTo(-5, -9, 0, -17)
      ..close();
    canvas.drawPath(cockpit, _fill(const Color(0xFF0B1022)));
    canvas.drawPath(cockpit, _stroke(const Color(0xFFFFFFFF), 0.8));
    canvas.drawCircle(const Offset(-1.2, -11), 1.2, _fill(const Color(0xFFFFFFFF)));
    canvas.restore();
  }
}
