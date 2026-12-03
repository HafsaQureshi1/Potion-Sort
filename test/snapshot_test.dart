import 'dart:io';
import 'dart:ui' as ui;

import 'package:elixir_sort/main.dart';
import 'package:elixir_sort/sound.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders screenshots to PNG. Does nothing unless SNAPSHOT_DIR is set.
/// Optional FONT_DIR: Flutter's material_fonts folder, so text and icons render
/// for real instead of as boxes.
///
///   SNAPSHOT_DIR=screenshots FONT_DIR=FLUTTER_SDK/bin/cache/artifacts/material_fonts flutter test test/snapshot_test.dart
Future<void> _loadFonts(String fontDir) async {
  Future<ByteData> read(String name) async => ByteData.sublistView(File('$fontDir/$name').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'))).load();
}

void main() {
  final dir = Platform.environment['SNAPSHOT_DIR'];
  final fontDir = Platform.environment['FONT_DIR'];

  Future<void> shoot(WidgetTester tester, Widget app, String name, {int frames = 30}) async {
    if (fontDir != null) await tester.runAsync(() => _loadFonts(fontDir));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app));
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory(dir!).createSync(recursive: true);
      File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  setUp(() {
    kUseGoogleFonts = false;
    Sfx.disabled = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('snapshot: menu', (tester) async {
    if (dir == null) return;
    await shoot(tester, const ElixirSortApp(), 'menu', frames: 40);
  });

  testWidgets('snapshot: sealed caps on every shape', (tester) async {
    if (dir == null) return;
    await shoot(
      tester,
      Directionality(
        textDirection: TextDirection.ltr,
        child: Backdrop(child: CustomPaint(painter: _CapsPainter(), size: Size.infinite)),
      ),
      'caps',
      frames: 2,
    );
  });

  for (final level in [1, 60]) {
    testWidgets('snapshot: level $level', (tester) async {
      if (dir == null) return;
      await shoot(tester, MaterialApp(debugShowCheckedModeBanner: false, home: GameScreen(levelNumber: level)), 'level_$level');
    });
  }
}

/// Every glass shape, full of one colour and capped (for checking the caps).
class _CapsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final styles = VialStyle.values;
    for (var i = 0; i < styles.length; i++) {
      final s = VialShape(56, 34, 4, 4, styles[i]);
      final col = i % 3, row = i ~/ 3;
      canvas.save();
      canvas.translate(30 + col * 120.0, 120 + row * 300.0);
      paintVial(canvas, s, layers: List.filled(4, i), seal: 1);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_CapsPainter old) => false;
}
