// Gera os arquivos de marca e da loja a partir do MESMO desenho usado no app (Art.brandMark).
//
//   flutter test tool/generate_brand_test.dart
//   dart run flutter_launcher_icons && dart run flutter_native_splash:create
//
// Saída: assets/brand/ (fontes do ícone e da splash), brand/ (marca para divulgação) e
// store/ (ícone 512 e feature graphic 1024×500 da Play Store).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nebula_rush/game/enemies.dart';
import 'package:nebula_rush/game/ships.dart';
import 'package:nebula_rush/render/art.dart';

const _bg = [ui.Color(0xFF0D1330), ui.Color(0xFF080B18), ui.Color(0xFF05070F)];

Future<void> _save(String path, int w, int h, void Function(ui.Canvas c) draw) async {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder));
  final image = await recorder.endRecording().toImage(w, h);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
  // ignore: avoid_print
  print('  $path  ${w}x$h');
}

void _background(ui.Canvas c, double w, double h, {bool stars = true}) {
  final rect = ui.Rect.fromLTWH(0, 0, w, h);
  c.drawRect(rect, ui.Paint()..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, _bg, [0, 0.55, 1]));
  void glow(double x, double y, double r, ui.Color color) => c.drawCircle(
      ui.Offset(x, y), r, ui.Paint()..shader = ui.Gradient.radial(ui.Offset(x, y), r, [color, color.withValues(alpha: 0)]));
  glow(w * 0.15, h * 0.08, w * 0.75, const ui.Color(0x3838E1FF));
  glow(w * 0.9, h * 0.9, w * 0.7, const ui.Color(0x29FF5CA8));
  if (!stars) return;
  var s = 2026;
  double rnd() => (s = (s * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff;
  final p = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
  for (var i = 0; i < (w * h / 9000).round(); i++) {
    c.drawCircle(ui.Offset(rnd() * w, rnd() * h), 0.6 + rnd() * 1.8 * w / 1024,
        p..color = ui.Color.fromRGBO(255, 255, 255, 0.15 + rnd() * 0.5));
  }
}

void _mark(ui.Canvas c, double cx, double cy, double size) {
  c.save();
  c.translate(cx, cy);
  c.scale(size / 220);
  Art.brandMark(c);
  c.restore();
}

ui.Paragraph _text(String text, double size, ui.Color color, {double spacing = 2, ui.Color? glow}) {
  final builder = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: ui.TextAlign.center))
    ..pushStyle(ui.TextStyle(
      fontFamily: 'Sora',
      fontWeight: ui.FontWeight.w800,
      fontSize: size,
      color: color,
      letterSpacing: spacing,
      shadows: glow == null ? null : [ui.Shadow(color: glow, blurRadius: size * 0.4)],
    ))
    ..addText(text);
  return builder.build()..layout(const ui.ParagraphConstraints(width: 4000));
}

void _drawText(ui.Canvas c, ui.Paragraph p, double cx, double y) {
  c.drawParagraph(p, ui.Offset(cx - p.maxIntrinsicWidth / 2 - (4000 - p.maxIntrinsicWidth) / 2, y));
}

Future<void> _loadSora() async {
  final loader = FontLoader('Sora');
  for (final w in ['400Regular', '600SemiBold', '700Bold', '800ExtraBold']) {
    final bytes = File('assets/fonts/Sora_$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

void main() {
  testWidgets('gera ícones e artes da loja', (tester) async {
    await tester.runAsync(() async {
      await _loadSora();

      // Ícone completo (iOS e lojas): marca sobre o fundo noturno.
      await _save('assets/brand/icon-1024.png', 1024, 1024, (c) {
        _background(c, 1024, 1024);
        _mark(c, 512, 512, 900);
      });
      // Primeiro plano do ícone adaptativo do Android (zona segura: 66% central).
      await _save('assets/brand/icon-foreground.png', 1024, 1024, (c) => _mark(c, 512, 512, 640));
      // Ícone monocromático (Android 13+ temas): silhueta da nave.
      await _save('assets/brand/icon-monochrome.png', 1024, 1024, (c) {
        c.save();
        c.translate(512, 520);
        c.scale(9);
        c.drawPath(Art.shipHull(HullShape.falcon), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
        c.restore();
      });
      // Splash: só a marca, fundo transparente (a cor vem da configuração da splash).
      await _save('assets/brand/splash.png', 768, 768, (c) => _mark(c, 384, 384, 600));

      // Marca para divulgação.
      await _save('brand/nebula-rush-marca.png', 1024, 1024, (c) => _mark(c, 512, 512, 980));
      await _save('brand/nebula-rush-icone.png', 1024, 1024, (c) {
        _background(c, 1024, 1024);
        _mark(c, 512, 512, 900);
      });
      await _save('brand/nebula-rush-logo-horizontal.png', 1600, 600, (c) {
        _mark(c, 300, 300, 520);
        final a = _text('NEBULA', 150, const ui.Color(0xFF38E1FF), glow: const ui.Color(0x8038E1FF));
        final b = _text('RUSH', 150, const ui.Color(0xFFFF5CA8), glow: const ui.Color(0x80FF5CA8));
        c.drawParagraph(a, const ui.Offset(560 - 0, 110));
        c.drawParagraph(b, const ui.Offset(560, 270));
      });

      // Play Store.
      await _save('store/play-store-icon-512.png', 512, 512, (c) {
        _background(c, 512, 512);
        _mark(c, 256, 256, 450);
      });
      await _save('store/feature-graphic-1024x500.png', 1024, 500, (c) {
        _background(c, 1024, 500);
        // Frota inimiga ao fundo.
        for (var i = 0; i < 5; i++) {
          c.save();
          c.translate(620 + i * 78.0, 90 + (i.isEven ? 0 : 26));
          c.scale(1.5);
          Art.enemy(c, i.isEven ? EnemyKind.wasp : EnemyKind.scout);
          c.restore();
        }
        c.save();
        c.translate(820, 300);
        c.scale(2.6);
        c.translate(0, 17);
        Art.flame(c, 22, const ui.Color(0xFFFF5CA8));
        c.translate(0, -17);
        Art.ship(c, ships.first);
        c.restore();
        _mark(c, 125, 250, 215);
        final a = _text('NEBULA', 92, const ui.Color(0xFF38E1FF), glow: const ui.Color(0x8038E1FF));
        final b = _text('RUSH', 92, const ui.Color(0xFFFF5CA8), glow: const ui.Color(0x80FF5CA8));
        final by = _text('UM JOGO ENTER TEIMENT', 18, const ui.Color(0xFF7A83A8), spacing: 4);
        _drawText(c, a, 455, 120);
        _drawText(c, b, 455, 215);
        _drawText(c, by, 455, 330);
      });

      // Paleta (referência rápida das cores da marca).
      await _save('brand/paleta.png', 1200, 300, (c) {
        c.drawRect(const ui.Rect.fromLTWH(0, 0, 1200, 300), ui.Paint()..color = const ui.Color(0xFF070A14));
        const colors = [0xFF070A14, 0xFF10162B, 0xFF38E1FF, 0xFFFF5CA8, 0xFFB99BFF, 0xFFFFC857, 0xFF3DFFB5, 0xFFF3F5FF];
        for (var i = 0; i < colors.length; i++) {
          c.drawRRect(ui.RRect.fromLTRBR(20 + i * 147.5, 40, 147.5 + i * 147.5, 260, const ui.Radius.circular(18)),
              ui.Paint()..color = ui.Color(colors[i]));
        }
      });
    });
  });
}
