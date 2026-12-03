// Builds all 60 levels, checks each one with the solver, and writes
// assets/levels.json. Run from the project folder:
//
//   dart run tool/generate_levels.dart
import 'dart:convert';
import 'dart:io';

import 'package:elixir_sort/puzzle.dart';

const levelCount = 60;

void main() {
  final levels = <Map<String, dynamic>>[];
  final sw = Stopwatch()..start();
  for (var n = 1; n <= levelCount; n++) {
    final t = sw.elapsedMilliseconds;
    final p = generateLevel(n);
    levels.add(p.toJson());
    stdout.writeln(
      'L$n colours=${p.colors} layers=${p.units} vials=${p.caps.length} '
      'sizes=${p.caps.join(",")} par=${p.par} (${sw.elapsedMilliseconds - t} ms)',
    );
  }
  File('assets/levels.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode(levels));
  stdout.writeln('Wrote ${levels.length} levels in ${sw.elapsed.inSeconds}s');
}
