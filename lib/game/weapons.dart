import 'dart:math' as math;

/// Arma principal de cada nave. O nível de potência (1–[maxPower]) sobe ao pegar núcleos
/// de energia na partida e cai um nível quando a nave é atingida.
enum WeaponKind { vulcan, laser, spread, homing, plasma, wave }

const maxPower = 8;

/// Um projétil disparado numa rajada.
class ShotSpec {
  const ShotSpec({
    required this.dx,
    required this.angle,
    required this.speed,
    required this.damage,
    this.radius = 4,
    this.pierce = 0,
    this.homing = false,
    this.wave = 0,
    this.splash = 0,
  });

  /// Deslocamento horizontal em relação ao nariz da nave.
  final double dx;

  /// Ângulo em radianos (0 = para cima; positivo = para a direita).
  final double angle;
  final double speed;
  final double damage;
  final double radius;

  /// Quantos inimigos extras o tiro atravessa.
  final int pierce;
  final bool homing;

  /// Amplitude da onda (arma "wave"); o sinal define o lado.
  final double wave;

  /// Raio da explosão ao acertar (arma "plasma").
  final double splash;
}

/// Intervalo entre rajadas, em segundos.
double fireInterval(WeaponKind kind, int power) {
  final p = power.clamp(1, maxPower);
  return switch (kind) {
    WeaponKind.vulcan => 0.115 - p * 0.003,
    WeaponKind.laser => 0.075,
    WeaponKind.spread => 0.18 - p * 0.004,
    WeaponKind.homing => 0.16,
    WeaponKind.plasma => 0.30 - p * 0.008,
    WeaponKind.wave => 0.12,
  };
}

/// Os projéteis de uma rajada no nível de potência [power].
List<ShotSpec> volley(WeaponKind kind, int power) {
  final p = power.clamp(1, maxPower);
  switch (kind) {
    case WeaponKind.vulcan:
      // Tiros paralelos que se abrem em leque nos níveis altos.
      const counts = [1, 2, 3, 3, 4, 5, 5, 6];
      final n = counts[p - 1];
      final shots = <ShotSpec>[];
      for (var i = 0; i < n; i++) {
        final c = i - (n - 1) / 2;
        final fan = p >= 4 ? c * 0.07 : 0.0;
        shots.add(ShotSpec(dx: c * 9, angle: fan, speed: 900, damage: 10 + p * 0.6, radius: 4));
      }
      return shots;
    case WeaponKind.laser:
      // Raios finos e rápidos que atravessam inimigos.
      const counts = [1, 1, 2, 2, 3, 3, 4, 4];
      final n = counts[p - 1];
      final pierce = p >= 5 ? 2 : 1;
      return [
        for (var i = 0; i < n; i++)
          ShotSpec(dx: (i - (n - 1) / 2) * 7, angle: 0, speed: 1300, damage: 7.5 + p * 0.5, radius: 3, pierce: pierce),
      ];
    case WeaponKind.spread:
      // Leque largo: ótimo para limpar formações.
      const counts = [3, 3, 5, 5, 7, 7, 9, 9];
      final n = counts[p - 1];
      final span = 0.34 + p * 0.06;
      return [
        for (var i = 0; i < n; i++)
          ShotSpec(
            dx: 0,
            angle: n == 1 ? 0 : -span / 2 + span * i / (n - 1),
            speed: 760,
            damage: 9 + p * 0.5,
            radius: 4.5,
          ),
      ];
    case WeaponKind.homing:
      // Mísseis que procuram o inimigo mais próximo + um tiro central.
      final missiles = [2, 2, 3, 4, 4, 5, 6, 6][p - 1];
      return [
        ShotSpec(dx: 0, angle: 0, speed: 950, damage: 9 + p * 0.5, radius: 4),
        for (var i = 0; i < missiles; i++)
          ShotSpec(
            dx: (i.isEven ? -1 : 1) * (10 + (i ~/ 2) * 8),
            angle: (i.isEven ? -1 : 1) * (0.5 + (i ~/ 2) * 0.25),
            speed: 560,
            damage: 6.5 + p * 0.45,
            radius: 4,
            homing: true,
          ),
      ];
    case WeaponKind.plasma:
      // Esferas lentas e pesadas que explodem ao tocar.
      final n = [1, 1, 2, 2, 3, 3, 3, 4][p - 1];
      final size = 9.0 + p * 0.8;
      return [
        for (var i = 0; i < n; i++)
          ShotSpec(
            dx: (i - (n - 1) / 2) * 16,
            angle: (i - (n - 1) / 2) * 0.08,
            speed: 620,
            damage: 30 + p * 2.2,
            radius: size,
            pierce: 1,
            splash: 34 + p * 3,
          ),
      ];
    case WeaponKind.wave:
      // Pares de projéteis que ondulam e cobrem uma faixa larga.
      final pairs = [1, 1, 2, 2, 3, 3, 4, 4][p - 1];
      return [
        for (var i = 0; i < pairs; i++) ...[
          ShotSpec(dx: -4 - i * 6, angle: 0, speed: 820, damage: 8.5 + p * 0.5, wave: 16 + i * 14),
          ShotSpec(dx: 4 + i * 6, angle: 0, speed: 820, damage: 8.5 + p * 0.5, wave: -(16.0 + i * 14)),
        ],
      ];
  }
}

/// Dano por segundo aproximado (usado na ficha da nave no hangar).
double approxDps(WeaponKind kind, int power) {
  final shots = volley(kind, power);
  var total = 0.0;
  for (final s in shots) {
    total += s.damage * (1 + s.pierce * 0.35) * (s.splash > 0 ? 1.4 : 1);
  }
  return total / fireInterval(kind, power);
}

/// Velocidade (x, y) de um projétil a partir do ângulo (0 = para cima).
(double, double) shotVelocity(double angle, double speed) => (math.sin(angle) * speed, -math.cos(angle) * speed);
