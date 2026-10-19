import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../game/rng.dart';
import '../theme/palette.dart';
import '../theme/tokens.dart';

/// Fundo das telas: gradiente noturno + dois brilhos (ciano e rosa) + estrelas.
/// Igual ao dos outros jogos da Enter Teiment.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key});

  @override
  Widget build(BuildContext context) => const Positioned.fill(
        child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _BackgroundPainter()))),
      );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: Palette.bgGradient,
        ).createShader(rect),
    );
    final big = math.max(size.width, size.height);
    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = RadialGradient(colors: [color, color.fade(0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    glow(Offset(size.width * 0.15, size.height * 0.08), big * 0.65, Palette.glowA);
    glow(Offset(size.width * 0.9, size.height * 0.85), big * 0.6, Palette.glowB);
    final rng = Rng(2026);
    final star = Paint()..color = Colors.white;
    for (var i = 0; i < 60; i++) {
      final x = rng.next() * size.width, y = rng.next() * size.height;
      final r = 0.6 + rng.next() * 1.3, o = 0.15 + rng.next() * 0.5;
      canvas.drawCircle(Offset(x, y), r, star..color = Colors.white.fade(o));
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) => false;
}

/// Toque com leve encolhida (a mesma sensação do PressableScale dos outros jogos).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.semanticLabel, this.sound = true});

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool sound;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                if (widget.sound) AppScope.read(context).sfx.click();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: Durations2.press,
          child: AnimatedOpacity(opacity: enabled ? 1 : 0.5, duration: Durations2.fast, child: widget.child),
        ),
      ),
    );
  }
}

enum ButtonVariant { primary, secondary, ghost, coin }

/// Botão do design system: primário com gradiente ciano, secundário e ghost.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.large = true,
    this.trailing,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final ButtonVariant variant;
  final bool large;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final height = large ? 60.0 : minTouch;
    final radius = large ? Radii.lg : Radii.md;
    final fg = switch (variant) {
      ButtonVariant.primary => Palette.onPrimary,
      ButtonVariant.coin => const Color(0xFF2A1A00),
      _ => Palette.text,
    };
    final decoration = switch (variant) {
      ButtonVariant.primary => BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(colors: Palette.primaryGradient),
          boxShadow: [BoxShadow(color: Palette.primary.fade(0.35), blurRadius: 24, offset: const Offset(0, 8))],
        ),
      ButtonVariant.coin => BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(colors: [Color(0xFFFFD77E), Color(0xFFFFB02E)]),
          boxShadow: [BoxShadow(color: Palette.coin.fade(0.3), blurRadius: 20, offset: const Offset(0, 6))],
        ),
      ButtonVariant.secondary => BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: Palette.surfaceAlt,
          border: Border.all(color: Palette.borderStrong),
        ),
      ButtonVariant.ghost => BoxDecoration(borderRadius: BorderRadius.circular(radius)),
    };
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: height,
        padding: EdgeInsets.symmetric(horizontal: large ? Space.xl : Space.md),
        decoration: decoration,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: large ? 22 : 18, color: fg), const SizedBox(width: Space.sm)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (large ? AppType.heading : AppType.bodyStrong).copyWith(color: fg),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: Space.sm), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Bolinha de moeda dourada.
class CoinDot extends StatelessWidget {
  const CoinDot({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [Color(0xFFFFE29A), Palette.coin], center: Alignment(-0.3, -0.3)),
          border: Border.all(color: const Color(0xFFFFE9B5), width: size * 0.08),
          boxShadow: [BoxShadow(color: Palette.coin.fade(0.45), blurRadius: size * 0.5)],
        ),
      );
}

/// Saldo de moedas no canto superior (pílula, como nos outros jogos).
class CoinBadge extends StatelessWidget {
  const CoinBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final coins = context.profile.coins;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      decoration: BoxDecoration(
        color: Palette.surface.fade(0.9),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: Palette.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const CoinDot(size: 20),
        const SizedBox(width: Space.sm),
        Text(context.t.number(coins), style: AppType.number.copyWith(fontSize: 18, height: 1.2, color: Palette.coin)),
      ]),
    );
  }
}

/// Cartão de superfície translúcida com borda sutil.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.lg), this.highlight, this.radius});
  final Widget child;
  final EdgeInsets padding;
  final Color? highlight;
  final double? radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: highlight != null ? highlight!.fade(0.1) : Palette.surface.fade(0.9),
          borderRadius: BorderRadius.circular(radius ?? Radii.lg),
          border: Border.all(color: highlight ?? Palette.border, width: highlight != null ? 1.4 : 1),
        ),
        child: child,
      );
}

/// Rótulo em caixa alta e espaçado (seções).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color = Palette.textDim});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: AppType.label.copyWith(color: color));
}

/// Logotipo em duas linhas: "NEBULA" em ciano e "RUSH" em rosa.
class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 44, this.byline = true});
  final double size;
  final bool byline;

  @override
  Widget build(BuildContext context) {
    final style = AppType.display.copyWith(fontSize: size, height: 1.05, letterSpacing: 2);
    final glow = [Shadow(color: Palette.primary.fade(0.45), blurRadius: 18)];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('NEBULA', style: style.copyWith(color: Palette.primary, shadows: glow)),
      Text('RUSH', style: style.copyWith(color: Palette.pink, shadows: [Shadow(color: Palette.pink.fade(0.45), blurRadius: 18)])),
      if (byline) ...[
        const SizedBox(height: Space.xs),
        Text(context.t.madeBy('Enter Teiment').toUpperCase(),
            style: AppType.label.copyWith(fontSize: 10, height: 1.4, color: Palette.textDim)),
      ],
    ]);
  }
}

/// Aviso rápido no rodapé (substitui o SnackBar padrão pelo estilo do jogo).
void showToast(BuildContext context, String message, {Color color = Palette.primary, IconData icon = Icons.check_circle}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      duration: const Duration(milliseconds: 2200),
      margin: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xl),
      content: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
        decoration: BoxDecoration(
          color: Palette.surfaceAlt,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: color.fade(0.6)),
          boxShadow: [BoxShadow(color: color.fade(0.2), blurRadius: 18)],
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: Space.sm),
          Expanded(child: Text(message, style: AppType.bodyStrong.copyWith(color: Palette.text))),
        ]),
      ),
    ));
}

/// Barrinhas de atributo (1–5) da ficha da nave.
class RatingBar extends StatelessWidget {
  const RatingBar({super.key, required this.label, required this.value, this.color = Palette.primary});
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 92, child: Text(label, style: AppType.caption.copyWith(color: Palette.textMuted))),
        Expanded(
          child: Row(children: [
            for (var i = 0; i < 5; i++)
              Expanded(
                child: Container(
                  height: 8,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: i < value ? color : Palette.surfaceAlt,
                    boxShadow: i < value ? [BoxShadow(color: color.fade(0.4), blurRadius: 6)] : null,
                  ),
                ),
              ),
          ]),
        ),
      ]);
}

/// Estrelinhas (0–3) de uma fase.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 14, this.max = 3});
  final int stars;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < max; i++)
          Icon(Icons.star_rounded, size: size, color: i < stars ? Palette.coin : Palette.textDim.fade(0.35)),
      ]);
}
