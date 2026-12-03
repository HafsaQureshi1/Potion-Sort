import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'puzzle.dart';

const int kLevelCount = 60;

/// The 60 levels, built and checked ahead of time by tool/generate_levels.dart.
class Levels {
  static List<Puzzle>? _cache;

  static Future<List<Puzzle>> all() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/levels.json');
    final list = [for (final j in jsonDecode(raw) as List) Puzzle.fromJson(j as Map<String, dynamic>)];
    _cache = list;
    return list;
  }

  static Future<Puzzle> get(int n) async => (await all())[n - 1];
}

/// Which levels are unlocked, stars earned, and the level in progress.
class Progress {
  static Future<int> unlocked() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getInt('unlocked') ?? 1).clamp(1, kLevelCount);
  }

  static Future<Map<int, int>> stars() async {
    final prefs = await SharedPreferences.getInstance();
    final out = <int, int>{};
    for (final s in prefs.getStringList('stars') ?? const <String>[]) {
      final parts = s.split(':');
      if (parts.length == 2) out[int.parse(parts[0])] = int.parse(parts[1]);
    }
    return out;
  }

  /// Saves the result (keeping the best star count) and unlocks the next level.
  static Future<void> complete(int level, int earned) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await stars();
    if ((all[level] ?? 0) < earned) all[level] = earned;
    await prefs.setStringList('stars', [for (final e in all.entries) '${e.key}:${e.value}']);
    final next = (level + 1).clamp(1, kLevelCount);
    if (next > (prefs.getInt('unlocked') ?? 1)) {
      await prefs.setInt('unlocked', next);
    }
  }

  // ---- Level in progress, so closing the app loses nothing ----

  static Future<void> saveRun(SavedRun run) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('run', jsonEncode(run.toJson()));
  }

  static Future<SavedRun?> savedRun() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('run');
    if (raw == null) return null;
    try {
      return SavedRun.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null; // unreadable save: start fresh
    }
  }

  /// The saved game for [level], only if it was made for this exact version of the level.
  static Future<SavedRun?> loadRun(int level, String signature) async {
    final run = await savedRun();
    return run != null && run.level == level && run.signature == signature ? run : null;
  }

  static Future<void> clearRun() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('run');
  }
}

class SavedRun {
  SavedRun({
    required this.level,
    required this.caps,
    required this.vials,
    required this.moves,
    required this.flaskUsed,
    required this.signature,
  });

  final int level;
  final List<int> caps; // includes the extra flask if it was added
  final List<List<int>> vials;
  final int moves;
  final bool flaskUsed;

  /// Which version of the level this save belongs to (see Puzzle.signature).
  final String? signature;

  Map<String, dynamic> toJson() => {'l': level, 'caps': caps, 'v': vials, 'm': moves, 'f': flaskUsed, 's': signature};

  factory SavedRun.fromJson(Map<String, dynamic> j) => SavedRun(
        level: j['l'] as int,
        caps: (j['caps'] as List).cast<int>(),
        vials: [for (final v in j['v'] as List) (v as List).cast<int>()],
        moves: j['m'] as int,
        flaskUsed: j['f'] as bool,
        signature: j['s'] as String?,
      );
}
