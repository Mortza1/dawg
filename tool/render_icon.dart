// Draws the launcher icon from the same painter the app uses.
//   flutter test tool/render_icon.dart && dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dawg/widgets/dawg_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _sky = [Color(0xFFA9DDFF), Color(0xFF5DB7FF)];

void main() {
  testWidgets('render launcher icons', (tester) async {
    await tester.runAsync(() async {
      // Full-bleed square for older launchers, transparent for adaptive ones.
      // Adaptive icons only guarantee the middle 66%.
      await _render('assets/icon.png', dog: 0.74, rounded: true);
      await _render('assets/icon_background.png', dog: 0);
      await _render('assets/icon_foreground.png', dog: 0.52, sky: false);
    });
  });
}

Future<void> _render(String path, {required double dog, bool sky = true, bool rounded = false}) async {
  const s = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (sky) {
    const rect = Rect.fromLTWH(0, 0, s, s);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _sky).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(rounded ? 230 : 0)), paint);
  }
  if (dog > 0) {
    // The drawing sits a little low on its grid, so nudge it up to centre.
    canvas.translate(s * (1 - dog) / 2, s * (1 - dog) / 2 + s * dog * 0.02);
    const DawgPainter().paint(canvas, const Size.square(s) * dog);
  }
  final image = await recorder.endRecording().toImage(s.toInt(), s.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}
