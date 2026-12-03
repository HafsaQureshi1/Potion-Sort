// Pure Dart (no Flutter imports) so the level generator tool can use it too.
import 'dart:math';

/// One level: vials (all one size), each holding layers of liquid from
/// bottom to top. Every colour has exactly [units] layers in total.
class Puzzle {
  Puzzle({
    required this.number,
    required this.units,
    required this.colors,
    required this.caps,
    required this.vials,
    required this.par,
  });

  final int number;

  /// Layers of each colour; a colour is finished when all of them share one vial.
  final int units;
  final int colors;

  /// Capacity (in layers) of each vial (all the same in generated levels).
  final List<int> caps;

  /// Starting layers per vial, bottom first.
  final List<List<int>> vials;

  /// Moves the solver needed: used for star ratings.
  final int par;

  /// A fingerprint of this exact level. A saved game stores it, so a save
  /// made for an older version of the level is never restored onto a new one.
  String get signature {
    final text = '$number|$units|${caps.join(",")}|${vials.map((v) => v.join(".")).join("/")}';
    var h = 0x811c9dc5; // FNV-1a, 32-bit
    for (final c in text.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  Map<String, dynamic> toJson() => {
        'n': number,
        'u': units,
        'c': colors,
        'caps': caps,
        'v': vials,
        'par': par,
      };

  factory Puzzle.fromJson(Map<String, dynamic> j) => Puzzle(
        number: j['n'] as int,
        units: j['u'] as int,
        colors: j['c'] as int,
        caps: (j['caps'] as List).cast<int>(),
        vials: [for (final v in j['v'] as List) (v as List).cast<int>()],
        par: j['par'] as int,
      );
}

// ---------------------------------------------------------------------------
// Rules
// ---------------------------------------------------------------------------

/// A vial is sealed (capped) only when it is exactly the size of one colour,
/// and full of that colour alone. A bigger vial holding a whole colour is not
/// done yet: the colour still has to move into a vial of the right size.
bool isSealed(List<int> vial, int cap, int units) =>
    cap == units && vial.length == units && vial.every((c) => c == vial.first);

/// Size of the run of same-coloured layers on top.
int topRun(List<int> vial) {
  if (vial.isEmpty) return 0;
  var k = 1;
  while (k < vial.length && vial[vial.length - 1 - k] == vial.last) {
    k++;
  }
  return k;
}

/// How many layers a pour from [from] to [to] would move (0 = not allowed).
/// The whole top run moves, as much as fits. Sealed vials can't be poured from.
int pourAmount(List<List<int>> vials, List<int> caps, int units, int from, int to) {
  if (from == to) return 0;
  final a = vials[from], b = vials[to];
  if (a.isEmpty || isSealed(a, caps[from], units)) return 0;
  final space = caps[to] - b.length;
  if (space <= 0) return 0;
  if (b.isNotEmpty && b.last != a.last) return 0;
  return min(topRun(a), space);
}

void pourLayers(List<List<int>> vials, int from, int to, int amount) {
  final a = vials[from], b = vials[to];
  for (var i = 0; i < amount; i++) {
    b.add(a.removeLast());
  }
}

bool isSolved(List<List<int>> vials, List<int> caps, int units) => [
  for (var i = 0; i < vials.length; i++) vials[i].isEmpty || isSealed(vials[i], caps[i], units),
].every((ok) => ok);

// ---------------------------------------------------------------------------
// Solver (depth-first with move ordering and a visited set)
// ---------------------------------------------------------------------------

class SolveResult {
  SolveResult(this.moves, this.nodes);
  final List<(int, int)>? moves;
  final int nodes; // states explored: a rough measure of how hard the level is
}

SolveResult solve(Puzzle p, {int maxNodes = 300000}) {
  final caps = p.caps;
  final units = p.units;
  final vials = [for (final v in p.vials) [...v]];
  final seen = <String>{};
  final path = <(int, int)>[];
  var nodes = 0;

  // Vials of equal size are interchangeable, so sort them within each size.
  final bySize = <int, List<int>>{};
  for (var i = 0; i < caps.length; i++) {
    bySize.putIfAbsent(caps[i], () => []).add(i);
  }
  final sizes = bySize.keys.toList()..sort();
  String key() {
    final sb = StringBuffer();
    for (final s in sizes) {
      final parts = [for (final i in bySize[s]!) String.fromCharCodes(vials[i].map((c) => 65 + c))]..sort();
      sb
        ..write(s)
        ..write(':')
        ..writeAll(parts, ',')
        ..write('|');
    }
    return sb.toString();
  }

  List<(int, int, int)> moves() {
    final out = <(int, int, int, int)>[]; // from, to, amount, score
    for (var f = 0; f < vials.length; f++) {
      if (vials[f].isEmpty || isSealed(vials[f], caps[f], units)) continue;
      final uniform = topRun(vials[f]) == vials[f].length;
      for (var t = 0; t < vials.length; t++) {
        final amt = pourAmount(vials, caps, units, f, t);
        if (amt == 0) continue;
        final target = vials[t];
        // Moving a single-colour vial into an empty one gains nothing, unless it
        // lands in a right-sized vial (where it can seal) or a bigger one.
        if (uniform && target.isEmpty && caps[t] <= caps[f] && !(caps[t] == units && caps[f] != units)) continue;
        var score = 0;
        if (target.isNotEmpty) score += 40 + amt * 4;
        final targetPure = target.isEmpty || topRun(target) == target.length;
        if (caps[t] == units && targetPure && target.length + amt == units) score += 100; // seals a colour
        if (amt == topRun(vials[f])) score += 10; // the whole run moves: frees what's below
        if (vials[f].length == amt) score += 5;
        if (target.isEmpty) score -= 5;
        out.add((f, t, amt, score));
      }
    }
    out.sort((a, b) => b.$4.compareTo(a.$4));
    return [for (final m in out) (m.$1, m.$2, m.$3)];
  }

  bool dfs() {
    if (isSolved(vials, caps, units)) return true;
    if (nodes++ > maxNodes) return false;
    if (!seen.add(key())) return false;
    for (final (f, t, amt) in moves()) {
      pourLayers(vials, f, t, amt);
      path.add((f, t));
      if (dfs()) return true;
      path.removeLast();
      pourLayers(vials, t, f, amt);
    }
    return false;
  }

  final ok = dfs();
  return SolveResult(ok ? path : null, nodes);
}

// ---------------------------------------------------------------------------
// Level generator
// ---------------------------------------------------------------------------

/// Colours in a level: 6 at level 1 (8 vials with the two helpers, two rows
/// of four), one more every six levels, up to 15.
int colorsFor(int n) => (6 + (n - 1) ~/ 6).clamp(6, 15);

/// Layers per colour: 4 for levels 1-30, 5 for 31-50, 6 for 51-60.
int unitsFor(int n) => n <= 30 ? 4 : (n <= 50 ? 5 : 6);

/// One random deal for level [n].
///
/// Every vial in a level is the same size: one per colour, all full at the
/// start, plus two empty ones (and [extraHelpers] more empties when a tight
/// deal turns out to have no solution).
Puzzle deal(int n, Random rng, {int extraHelpers = 0}) {
  final colors = colorsFor(n);
  final units = unitsFor(n);

  final caps = <int>[
    for (var i = 0; i < colors; i++) units, // right-sized vials, full at the start
    for (var i = 0; i < 2 + extraHelpers; i++) units, // empty vials to work with
  ];

  // Fill the right-sized vials with every layer, in random order.
  final layers = [for (var c = 0; c < colors; c++) for (var k = 0; k < units; k++) c]..shuffle(rng);
  final vials = [for (final _ in caps) <int>[]];
  for (var i = 0; i < layers.length; i++) {
    vials[i ~/ units].add(layers[i]);
  }
  // Shuffle vial order so the empty ones land in different spots.
  final order = List.generate(caps.length, (i) => i)..shuffle(rng);
  return Puzzle(
    number: n,
    units: units,
    colors: colors,
    caps: [for (final i in order) caps[i]],
    vials: [for (final i in order) vials[i]],
    par: 0,
  );
}

/// Builds level [n]: deals several candidates, keeps only ones the solver can
/// finish, and returns the one in the middle by solver effort.
Puzzle generateLevel(int n, {int candidates = 6, int maxNodes = 300000}) {
  final rng = Random(n * 104729 + 7);
  final solved = <(Puzzle, int)>[]; // candidate, solver effort
  var tries = 0;
  while ((solved.isEmpty || tries < candidates) && tries < candidates * 6) {
    tries++;
    // Start with the tightest helpers; add a spare vial only after repeated failures.
    final p = deal(n, rng, extraHelpers: tries > candidates * 3 ? 1 : 0);
    // Skip deals where a vial is already finished.
    if ([for (var i = 0; i < p.vials.length; i++) isSealed(p.vials[i], p.caps[i], p.units)].any((s) => s)) continue;
    final r = solve(p, maxNodes: maxNodes);
    if (r.moves == null) continue;
    solved.add((
      Puzzle(number: n, units: p.units, colors: p.colors, caps: p.caps, vials: p.vials, par: r.moves!.length),
      r.nodes,
    ));
  }
  if (solved.isEmpty) throw StateError('No solvable deal found for level $n');
  // Take the middle one by solver effort: a fair challenge, not the cruellest deal.
  solved.sort((a, b) => a.$2.compareTo(b.$2));
  return solved[solved.length ~/ 2].$1;
}
