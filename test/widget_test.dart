import 'dart:convert';
import 'dart:io';

import 'package:elixir_sort/main.dart';
import 'package:elixir_sort/progress.dart';
import 'package:elixir_sort/puzzle.dart';
import 'package:elixir_sort/sound.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<Puzzle> _levels() => [
      for (final j in jsonDecode(File('assets/levels.json').readAsStringSync()) as List)
        Puzzle.fromJson(j as Map<String, dynamic>),
    ];

void main() {
  setUp(() {
    kUseGoogleFonts = false;
    Sfx.disabled = true;
    SharedPreferences.setMockInitialValues({});
  });

  test('all 60 levels are well formed', () {
    final levels = _levels();
    expect(levels.length, kLevelCount);
    for (final p in levels) {
      final counts = <int, int>{};
      for (final v in p.vials) {
        for (final c in v) {
          counts[c] = (counts[c] ?? 0) + 1;
        }
      }
      expect(counts.length, p.colors, reason: 'level ${p.number}');
      expect(counts.values.every((n) => n == p.units), isTrue, reason: 'level ${p.number}');
      for (var i = 0; i < p.vials.length; i++) {
        expect(p.vials[i].length, lessThanOrEqualTo(p.caps[i]), reason: 'level ${p.number} vial $i overflows');
      }
      expect([for (var i = 0; i < p.vials.length; i++) isSealed(p.vials[i], p.caps[i], p.units)].any((x) => x), isFalse,
          reason: 'level ${p.number} starts with a sealed vial');
      expect(p.caps.where((c) => c == p.units).length, greaterThanOrEqualTo(p.colors),
          reason: 'level ${p.number} needs a right-sized vial per colour');
      expect(p.caps.every((c) => c == p.units), isTrue, reason: 'level ${p.number}: every vial is the same size');
      expect(p.colors, greaterThanOrEqualTo(6), reason: 'level ${p.number} needs enough colours');
      if (p.number == 1) expect(p.caps.length, 8, reason: 'level 1 starts with 8 vials');
    }
  });

  test('sample levels are solvable', () {
    final levels = _levels();
    for (final n in [1, 2, 21, 41]) {
      expect(solve(levels[n - 1]).moves, isNotNull, reason: 'level $n');
    }
  });

  test('pour rules: same colour or empty, whole top run, sealed vials locked', () {
    final vials = [
      [0, 1, 1],
      [2, 1],
      <int>[],
      [3, 3, 3, 3],
    ];
    final caps = [4, 3, 4, 4];
    expect(pourAmount(vials, caps, 4, 0, 1), 1); // only one space left
    expect(pourAmount(vials, caps, 4, 0, 2), 2); // whole run of 1s
    expect(pourAmount(vials, caps, 4, 1, 0), 1);
    expect(pourAmount(vials, caps, 4, 2, 0), 0); // empty source
    expect(pourAmount(vials, caps, 4, 3, 2), 0); // sealed vial can't pour
    expect(isSealed(vials[3], 4, 4), isTrue);
    // A whole colour in a bigger vial is not sealed: it must move to a right-sized one.
    expect(isSealed([3, 3, 3, 3], 5, 4), isFalse);
    expect(pourAmount([[3, 3, 3, 3], <int>[]], [5, 4], 4, 0, 1), 4);
  });

  testWidgets('splash leads to the menu, Play opens level 1', (tester) async {
    await tester.pumpWidget(const ElixirSortApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('All levels'), findsOneWidget);
    await tester.ensureVisible(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('0 moves'), findsOneWidget);
  });

  testWidgets('a level reopens where it was left', (tester) async {
    final p = _levels().first;
    // Saved: two moves in, extra flask used.
    final saved = SavedRun(
      level: 1,
      caps: [...p.caps, p.units],
      vials: [...p.vials, <int>[]],
      moves: 2,
      flaskUsed: true,
      signature: p.signature,
    );
    SharedPreferences.setMockInitialValues({'flutter.run': jsonEncode(saved.toJson())});
    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelNumber: 1)));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('2 moves'), findsOneWidget);
  });

  testWidgets('a save from an older version of the level is not restored', (tester) async {
    final p = _levels().first;
    // Same level number, but made for different vials (or with no signature at all).
    final stale = SavedRun(level: 1, caps: p.caps, vials: p.vials, moves: 15, flaskUsed: false, signature: 'old');
    SharedPreferences.setMockInitialValues({'flutter.run': jsonEncode(stale.toJson())});
    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelNumber: 1)));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('0 moves'), findsOneWidget);
  });

  testWidgets('game fits a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: GameScreen(levelNumber: 60)));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });
}
