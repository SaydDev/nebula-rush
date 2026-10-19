import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/ships.dart';
import '../render/art.dart';

/// Nave desenhada em vetor (nítida em qualquer tamanho), com chama do motor animada.
class ShipView extends StatefulWidget {
  const ShipView({super.key, required this.ship, this.size = 120, this.animate = true, this.dim = false});

  final ShipDef ship;
  final double size;
  final bool animate;

  /// Escurece (nave ainda não comprada).
  final bool dim;

  @override
  State<ShipView> createState() => _ShipViewState();
}

class _ShipViewState extends State<ShipView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) => _time.value = elapsed.inMicroseconds / 1e6);
    if (widget.animate) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.size,
        child: RepaintBoundary(
          child: CustomPaint(painter: _ShipPainter(widget.ship, _time, widget.dim, widget.animate)),
        ),
      );
}

class _ShipPainter extends CustomPainter {
  _ShipPainter(this.ship, this.time, this.dim, this.animate) : super(repaint: time);
  final ShipDef ship;
  final ValueNotifier<double> time;
  final bool dim;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final s = size.width / 80;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2 + (animate ? math.sin(t * 2) * 2 * s : 0) - 4 * s);
    canvas.scale(s);
    if (dim) {
      canvas.saveLayer(null, Paint()..color = const Color(0x66FFFFFF));
    }
    final accent = Color(ship.accent);
    final flicker = animate ? 0.85 + 0.25 * math.sin(t * 40) * math.sin(t * 23) : 1.0;
    for (final x in const [-7.0, 7.0]) {
      canvas.save();
      canvas.translate(x, 17);
      Art.flame(canvas, 20 * flicker, accent);
      canvas.restore();
    }
    Art.ship(canvas, ship);
    if (dim) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShipPainter old) => old.ship != ship || old.dim != dim;
}

/// Símbolo da marca (o mesmo do ícone do app).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: size, child: CustomPaint(painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 220);
    Art.brandMark(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
