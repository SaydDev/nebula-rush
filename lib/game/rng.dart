import 'dart:math' as math;

/// Gerador pseudoaleatório determinístico (mulberry32). Mesma semente → mesma fase,
/// o que deixa as fases reproduzíveis e os testes estáveis.
class Rng {
  Rng(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  /// Número em [0, 1).
  double next() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = _imul(t ^ (t >> 15), t | 1);
    t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0;
  }

  double range(double min, double max) => min + (max - min) * next();

  int intRange(int min, int maxInclusive) => min + (next() * (maxInclusive - min + 1)).floor();

  bool chance(double p) => next() < p;

  T pick<T>(List<T> items) => items[(next() * items.length).floor().clamp(0, items.length - 1)];

  static int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;
}

double clampD(double v, double min, double max) => v < min ? min : (v > max ? max : v);

double lerpD(double a, double b, double t) => a + (b - a) * t;

double smoothstep(double t) {
  final x = clampD(t, 0, 1);
  return x * x * (3 - 2 * x);
}

double dist2(double ax, double ay, double bx, double by) {
  final dx = ax - bx;
  final dy = ay - by;
  return dx * dx + dy * dy;
}

/// Ângulo de (x, y) para (tx, ty), com 0 apontando para baixo da tela (+y).
double angleTo(double x, double y, double tx, double ty) => math.atan2(tx - x, ty - y);
