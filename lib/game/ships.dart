import 'dart:math' as math;

import 'weapons.dart';

/// Formato do casco (o desenho fica em render/art.dart).
enum HullShape { falcon, blade, storm, comet, titan, phoenix }

/// Naves do hangar. Cada uma tem uma arma diferente; as cores são da paleta Neon Noite.
class ShipDef {
  const ShipDef({
    required this.id,
    required this.price,
    required this.weapon,
    required this.hull,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.upgradeBase,
  });

  final String id;

  /// Preço em moedas (0 = já vem com o jogo).
  final int price;
  final WeaponKind weapon;
  final HullShape hull;

  /// Cores ARGB (a lógica do jogo não depende do Flutter).
  final int primary;
  final int secondary;
  final int accent;

  /// Custo da primeira melhoria; as seguintes crescem 38% a cada nível.
  final int upgradeBase;
}

const maxShipLevel = 12;

const ships = <ShipDef>[
  ShipDef(
    id: 'falcon',
    price: 0,
    weapon: WeaponKind.vulcan,
    hull: HullShape.falcon,
    primary: 0xFF38E1FF,
    secondary: 0xFF2A9DFF,
    accent: 0xFFFF5CA8,
    upgradeBase: 120,
  ),
  ShipDef(
    id: 'blade',
    price: 1800,
    weapon: WeaponKind.laser,
    hull: HullShape.blade,
    primary: 0xFFFF5CA8,
    secondary: 0xFFB0307A,
    accent: 0xFF38E1FF,
    upgradeBase: 160,
  ),
  ShipDef(
    id: 'storm',
    price: 3600,
    weapon: WeaponKind.spread,
    hull: HullShape.storm,
    primary: 0xFF3DFFB5,
    secondary: 0xFF1F9C78,
    accent: 0xFFFFC857,
    upgradeBase: 200,
  ),
  ShipDef(
    id: 'comet',
    price: 6200,
    weapon: WeaponKind.homing,
    hull: HullShape.comet,
    primary: 0xFFFFC857,
    secondary: 0xFFE07B2A,
    accent: 0xFF38E1FF,
    upgradeBase: 250,
  ),
  ShipDef(
    id: 'titan',
    price: 9500,
    weapon: WeaponKind.plasma,
    hull: HullShape.titan,
    primary: 0xFFB99BFF,
    secondary: 0xFF6A4BD8,
    accent: 0xFF3DFFB5,
    upgradeBase: 310,
  ),
  ShipDef(
    id: 'phoenix',
    price: 14000,
    weapon: WeaponKind.wave,
    hull: HullShape.phoenix,
    primary: 0xFFFF7A59,
    secondary: 0xFFFF5CA8,
    accent: 0xFFFFC857,
    upgradeBase: 380,
  ),
];

ShipDef shipById(String id) => ships.firstWhere((s) => s.id == id, orElse: () => ships.first);

/// Multiplicador de dano pelo nível da nave (melhorias do hangar): +15% por nível.
double damageMultiplier(int level) => 1 + 0.15 * (level.clamp(1, maxShipLevel) - 1);

/// Custo para subir do [level] atual para o próximo (null se já está no máximo).
int? upgradeCost(ShipDef ship, int level) {
  if (level >= maxShipLevel) return null;
  final raw = ship.upgradeBase * math.pow(1.38, level - 1);
  return (raw / 10).round() * 10;
}

/// Potência inicial da arma ao começar uma fase: melhorias altas dão uma vantagem.
int startPower(int shipLevel) => shipLevel >= 10 ? 3 : (shipLevel >= 5 ? 2 : 1);

/// Nota de 1 a 5 de cada atributo, para as barras da ficha no hangar.
class ShipRating {
  const ShipRating(this.power, this.rate, this.coverage);
  final int power;
  final int rate;
  final int coverage;
}

ShipRating ratingOf(WeaponKind kind) => switch (kind) {
      WeaponKind.vulcan => const ShipRating(3, 4, 3),
      WeaponKind.laser => const ShipRating(3, 5, 2),
      WeaponKind.spread => const ShipRating(3, 3, 5),
      WeaponKind.homing => const ShipRating(3, 3, 4),
      WeaponKind.plasma => const ShipRating(5, 2, 3),
      WeaponKind.wave => const ShipRating(4, 4, 4),
    };
