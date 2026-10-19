import 'dart:math' as math;

/// Caminho suave (Catmull-Rom) amostrado por comprimento de arco: os inimigos andam por ele
/// com velocidade constante. Coordenadas em unidades do mundo.
class FlightPath {
  FlightPath(List<(double, double)> points, {int samplesPerSegment = 16}) {
    assert(points.length >= 2);
    final pts = [points.first, ...points, points.last];
    for (var i = 1; i < pts.length - 2; i++) {
      final p0 = pts[i - 1], p1 = pts[i], p2 = pts[i + 1], p3 = pts[i + 2];
      for (var s = 0; s < samplesPerSegment; s++) {
        final t = s / samplesPerSegment;
        _xs.add(_cr(p0.$1, p1.$1, p2.$1, p3.$1, t));
        _ys.add(_cr(p0.$2, p1.$2, p2.$2, p3.$2, t));
      }
    }
    _xs.add(points.last.$1);
    _ys.add(points.last.$2);
    _lengths.add(0);
    for (var i = 1; i < _xs.length; i++) {
      final dx = _xs[i] - _xs[i - 1];
      final dy = _ys[i] - _ys[i - 1];
      _lengths.add(_lengths[i - 1] + math.sqrt(dx * dx + dy * dy));
    }
  }

  final _xs = <double>[];
  final _ys = <double>[];
  final _lengths = <double>[];

  double get length => _lengths.last;

  /// Posição a [distance] unidades do começo (limitada ao fim do caminho).
  (double, double) at(double distance) {
    if (distance <= 0) return (_xs.first, _ys.first);
    if (distance >= length) return (_xs.last, _ys.last);
    var lo = 0, hi = _lengths.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (_lengths[mid] < distance) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final span = _lengths[hi] - _lengths[lo];
    final t = span <= 0 ? 0.0 : (distance - _lengths[lo]) / span;
    return (_xs[lo] + (_xs[hi] - _xs[lo]) * t, _ys[lo] + (_ys[hi] - _ys[lo]) * t);
  }

  static double _cr(double p0, double p1, double p2, double p3, double t) {
    final t2 = t * t, t3 = t2 * t;
    return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3);
  }
}

/// Moldes de trajetória em coordenadas normalizadas (0–1 da largura/altura da tela).
/// O último ponto é ignorado nas entradas de formação: lá o inimigo vai para o seu lugar.
enum PathShape { swoopLeft, swoopRight, loopLeft, loopRight, dropCenter, sideLeft, sideRight, sCurve, zigzag, cross }

List<(double, double)> shapePoints(PathShape shape) => switch (shape) {
      PathShape.swoopLeft => const [(-0.12, 0.10), (0.25, 0.30), (0.55, 0.45), (0.80, 0.30), (0.60, 0.15)],
      PathShape.swoopRight => const [(1.12, 0.10), (0.75, 0.30), (0.45, 0.45), (0.20, 0.30), (0.40, 0.15)],
      PathShape.loopLeft => const [(0.15, -0.08), (0.20, 0.35), (0.42, 0.52), (0.55, 0.38), (0.38, 0.25)],
      PathShape.loopRight => const [(0.85, -0.08), (0.80, 0.35), (0.58, 0.52), (0.45, 0.38), (0.62, 0.25)],
      PathShape.dropCenter => const [(0.50, -0.10), (0.50, 0.12), (0.50, 0.22)],
      PathShape.sideLeft => const [(-0.12, 0.42), (0.30, 0.38), (0.55, 0.25)],
      PathShape.sideRight => const [(1.12, 0.42), (0.70, 0.38), (0.45, 0.25)],
      // Moldes de passagem (o inimigo atravessa a tela e vai embora).
      PathShape.sCurve => const [(0.15, -0.08), (0.85, 0.22), (0.15, 0.48), (0.85, 0.74), (0.50, 1.12)],
      PathShape.zigzag => const [(-0.10, 0.08), (0.90, 0.20), (0.10, 0.36), (0.90, 0.52), (1.12, 0.62)],
      PathShape.cross => const [(-0.10, 0.05), (0.40, 0.30), (0.75, 0.62), (1.12, 0.95)],
    };

/// Espelha um molde horizontalmente (x → 1 − x).
List<(double, double)> mirrorPoints(List<(double, double)> points) => [for (final p in points) (1 - p.$1, p.$2)];
