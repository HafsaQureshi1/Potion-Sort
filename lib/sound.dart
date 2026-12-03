import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Short sound effects + haptics. Sounds live in assets/sounds/*.wav.
class Sfx {
  Sfx._();
  static final Sfx instance = Sfx._();

  static const _names = ['tap', 'seal', 'invalid', 'win', 'star', 'undo', 'flask'];

  // The pour is a real recording ("Water Glass Pour" by BudgetPixel AI,
  // CC BY 4.0). We play only its best stretch, fading in and out.
  static const _pourFrom = Duration(milliseconds: 1100);
  static const _pourLength = Duration(milliseconds: 900);
  AudioPlayer? _pour;
  Timer? _pourFade;

  final Map<String, AudioPool> _pools = {};
  final ValueNotifier<bool> enabled = ValueNotifier(true);

  /// Tests turn this off so no audio plugin is touched.
  static bool disabled = false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    enabled.value = prefs.getBool('sound') ?? true;
    if (disabled) return;
    try {
      // Let the player's own music keep playing under the game sounds.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    for (final n in _names) {
      try {
        _pools[n] = await AudioPool.create(source: AssetSource('sounds/$n.wav'), maxPlayers: 2);
      } catch (_) {
        // A missing sound should never break the game.
      }
    }
    try {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.stop);
      await p.setSource(AssetSource('sounds/pour.mp3'));
      _pour = p;
    } catch (_) {}
  }

  /// Water pouring into a glass: a slice of the recording that fades in,
  /// runs for the length of the stream, and fades out.
  Future<void> playPour({double volume = 1}) async {
    final p = _pour;
    if (!enabled.value || disabled || p == null) return;
    _pourFade?.cancel();
    try {
      await p.setVolume(0);
      await p.seek(_pourFrom);
      await p.resume();
    } catch (_) {
      return;
    }
    final started = DateTime.now();
    const fadeIn = 80, fadeOut = 260;
    final total = _pourLength.inMilliseconds;
    _pourFade = Timer.periodic(const Duration(milliseconds: 30), (t) {
      final ms = DateTime.now().difference(started).inMilliseconds;
      if (ms >= total) {
        t.cancel();
        p.pause();
        return;
      }
      final level = ms < fadeIn ? ms / fadeIn : (ms > total - fadeOut ? (total - ms) / fadeOut : 1.0);
      p.setVolume((level * volume).clamp(0.0, 1.0));
    });
  }

  Future<void> toggle() async {
    enabled.value = !enabled.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound', enabled.value);
    if (enabled.value) play('tap');
  }

  void play(String name, {double volume = 1}) {
    if (!enabled.value || disabled) return;
    _pools[name]?.start(volume: volume).catchError((_) => () async {});
  }

  void haptic([HapticKind kind = HapticKind.light]) {
    if (!enabled.value || disabled || kIsWeb) return;
    switch (kind) {
      case HapticKind.light:
        HapticFeedback.lightImpact();
      case HapticKind.medium:
        HapticFeedback.mediumImpact();
      case HapticKind.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}

enum HapticKind { light, medium, heavy }
