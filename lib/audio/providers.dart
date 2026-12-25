import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import 'audio_output.dart';

/// Loaded before the app starts.
final prefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override in main'),
);

final audioOutputProvider = Provider<AudioOutput>((ref) => PcmAudioOutput());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

typedef LoopLoader = Future<Float32List> Function(Sound sound);

// Top level, so that the isolate captures nothing but the sound.
Future<Float32List> _synthesizeInIsolate(Sound sound) =>
    Isolate.run(() => synthesizeSound(sound));

final loopLoaderProvider = Provider<LoopLoader>((ref) => _synthesizeInIsolate);

final keepAwakeProvider = Provider<Future<void> Function(bool)>(
  (ref) =>
      (on) => WakelockPlus.toggle(enable: on),
);
