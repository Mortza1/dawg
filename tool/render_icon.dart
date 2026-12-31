// Draws the launcher icon from the same painter the app uses.
//   flutter test tool/render_icon.dart && dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dawg/widgets/dawg_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _ground = [Color(0xFFFFC65C), Color(0xFFFF8A2B)];

void main() {
  testWidgets('render launcher icons', (tester) async {
    await tester.runAsync(() async {
      // Full-bleed square for older launchers, transparent for adaptive ones.
      // Adaptive icons only guarantee the middle 66%.
      await _render('assets/icon.png', dawg: 0.86, rounded: true);
      await _render('assets/icon_background.png', dawg: 0);
      await _render('assets/icon_foreground.png', dawg: 0.63, ground: false);
    });
  });
}

Future<void> _render(String path, {required double dawg, bool ground = true, bool rounded = false}) async {
  const s = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const rect = Rect.fromLTWH(0, 0, s, s);
  canvas.clipRRect(RRect.fromRectAndRadius(rect, Radius.circular(rounded ? 230 : 0)));
  if (ground) {
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _ground).createShader(rect);
    canvas.drawRect(rect, paint);
  }
  if (dawg > 0) {
    // Shoulders run off the bottom edge; ears stay inside a round mask.
    canvas.translate(s * (1 - dawg) / 2, s * (rounded ? 0.13 : 0.225));
    const DawgPainter(bleed: true).paint(canvas, const Size.square(s) * dawg);
  }
  final image = await recorder.endRecording().toImage(s.toInt(), s.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}
