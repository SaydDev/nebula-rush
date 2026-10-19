import 'package:flutter/painting.dart';

/// Paleta "Neon Noite" — a mesma do Spiral Rush e do Serpent Rush, para os jogos
/// da Enter Teiment terem a mesma identidade. Fundo escuro profundo, ciano e rosa com brilho.
abstract final class Palette {
  static const bg = Color(0xFF070A14);
  static const bgGradient = [Color(0xFF0D1330), Color(0xFF080B18), Color(0xFF05070F)];
  static const surface = Color(0xFF10162B);
  static const surfaceAlt = Color(0xFF171F3B);
  static const border = Color(0x1F94A3FF);
  static const borderStrong = Color(0x4794A3FF);
  static const text = Color(0xFFF3F5FF);
  static const textMuted = Color(0xFFA3ACCF);
  static const textDim = Color(0xFF7A83A8);
  static const primary = Color(0xFF38E1FF);
  static const primaryGradient = [Color(0xFF4FE8FF), Color(0xFF2A9DFF)];
  static const onPrimary = Color(0xFF04121F);
  static const cyan = Color(0xFF38E1FF);
  static const pink = Color(0xFFFF5CA8);
  static const violet = Color(0xFFB99BFF);
  static const mint = Color(0xFF3DFFB5);
  static const coin = Color(0xFFFFC857);
  static const success = Color(0xFF3DF5A0);
  static const danger = Color(0xFFFF5C7A);
  static const glowA = Color(0x3838E1FF);
  static const glowB = Color(0x29FF5CA8);
}

extension ColorAlpha on Color {
  /// Mesma cor com outra opacidade (0–1).
  Color fade(double opacity) => withValues(alpha: opacity.clamp(0.0, 1.0));
}
