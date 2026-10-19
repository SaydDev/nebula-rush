import 'package:flutter/material.dart';

import 'palette.dart';

/// Escala de espaçamento em múltiplos de 4 (igual aos outros jogos da Enter Teiment).
abstract final class Space {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
  static const huge = 48.0;
}

abstract final class Radii {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

/// Área mínima de toque (Material recomenda 48dp; nunca menos de 44).
const minTouch = 48.0;

/// Sora: geométrica, técnica e muito legível em telas pequenas. Alfabetos que a Sora não
/// cobre (cirílico, chinês, japonês, devanágari) caem na fonte do sistema automaticamente.
const fontFamily = 'Sora';

abstract final class AppType {
  static const display = TextStyle(
      fontFamily: fontFamily, fontWeight: FontWeight.w800, fontSize: 34, height: 40 / 34, letterSpacing: -0.5);
  static const title = TextStyle(
      fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 24, height: 30 / 24, letterSpacing: -0.3);
  static const heading = TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 18, height: 24 / 18);
  static const body = TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w400, fontSize: 15, height: 22 / 15);
  static const bodyStrong =
      TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15, height: 22 / 15);
  static const label = TextStyle(
      fontFamily: fontFamily, fontWeight: FontWeight.w700, fontSize: 12, height: 16 / 12, letterSpacing: 1.4);
  static const caption = TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w400, fontSize: 12, height: 16 / 12);
  static const number = TextStyle(
    fontFamily: fontFamily,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: 28 / 22,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// Durações curtas: o jogo deve parecer rápido e responsivo.
abstract final class Durations2 {
  static const press = Duration(milliseconds: 90);
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 380);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: fontFamily,
    scaffoldBackgroundColor: Palette.bg,
    colorScheme: const ColorScheme.dark(
      primary: Palette.primary,
      onPrimary: Palette.onPrimary,
      secondary: Palette.pink,
      surface: Palette.surface,
      onSurface: Palette.text,
      error: Palette.danger,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Palette.text, displayColor: Palette.text, fontFamily: fontFamily),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Palette.onPrimary : Palette.textMuted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Palette.primary : Palette.surfaceAlt),
      trackOutlineColor: const WidgetStatePropertyAll(Palette.borderStrong),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Palette.primary,
      inactiveTrackColor: Palette.surfaceAlt,
      thumbColor: Palette.primary,
      overlayColor: Color(0x2238E1FF),
    ),
  );
}
