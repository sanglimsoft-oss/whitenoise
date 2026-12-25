import 'dart:typed_data';

import 'mixer.dart';
import 'tone.dart';

/// Track key of the tone generator.
const String toneKey = 'tone';

class _Voice {
  Float32List? loop;
  ToneGenerator? tone;
  int position = 0;
  int rightOffset = 0;
  double volume = 0;
  double gain = 0;
  bool removed = false;
}

/// Mixes looped clips and one tone into blocks of 16-bit stereo audio.
///
/// Every change of gain is ramped across one block, so adding, removing,
/// pausing and fading never click.
class MixEngine {
  /// Creates an empty engine.
  MixEngine({this.sampleRate = 44100});

  /// Frames per second.
  final int sampleRate;

  final Map<String, _Voice> _voices = {};
  double _level = 0;

  /// Master slider position, 0..1.
  double master = 1;

  /// Keys of the tracks that are part of the mix.
  Set<String> get keys => {
        for (final entry in _voices.entries)
          if (!entry.value.removed) entry.key,
      };

  /// Adds or updates a looped mono clip. With [stereo] the right channel
  /// plays the same loop half a turn later.
  void setLoop(
    String key,
    Float32List loop, {
    required double volume,
    bool stereo = false,
  }) {
    if (loop.isEmpty) throw ArgumentError.value(loop.length, 'loop');
    final voice = _voices.putIfAbsent(key, _Voice.new);
    voice
      ..loop = loop
      ..rightOffset = stereo ? loop.length ~/ 2 : 0
      ..position = voice.position % loop.length
      ..volume = volume
      ..removed = false;
  }

  /// Adds or retunes the tone track.
  void setTone(double hz, {double beatHz = 0, required double volume}) {
    final voice = _voices.putIfAbsent(toneKey, _Voice.new);
    final tone = voice.tone;
    if (tone == null) {
      voice.tone = ToneGenerator(
        sampleRate: sampleRate,
        frequency: hz,
        beatHz: beatHz,
      );
    } else {
      tone.setFrequency(hz, beatHz: beatHz);
    }
    voice
      ..volume = volume
      ..removed = false;
  }

  /// Changes the slider of one track.
  void setVolume(String key, double volume) => _voices[key]?.volume = volume;

  /// Fades a track out over the next block and drops it.
  void remove(String key) => _voices[key]?.removed = true;

  /// Forgets the current level, so that the next block fades in.
  void mute() => _level = 0;

  /// The next [frames] frames as interleaved stereo. [level] scales the whole
  /// mix; it is used for the sleep fade, ducking and pausing.
  Int16List render(int frames, {double level = 1}) {
    final mix = Float64List(frames * 2);
    for (final entry in _voices.entries.toList()) {
      final voice = entry.value;
      final generator = voice.tone;
      final target = voice.removed
          ? 0.0
          : trackGain(
              volume: voice.volume,
              master: master,
              isTone: generator != null,
            );
      final start = voice.gain;
      final step = (target - start) / frames;
      if (generator != null) {
        final block = generator.generate(frames);
        for (var i = 0; i < frames; i++) {
          final gain = start + step * (i + 1);
          mix[i * 2] += block[i * 2] * gain;
          mix[i * 2 + 1] += block[i * 2 + 1] * gain;
        }
      } else {
        final loop = voice.loop!;
        final length = loop.length;
        var position = voice.position;
        var right = (position + voice.rightOffset) % length;
        for (var i = 0; i < frames; i++) {
          final gain = start + step * (i + 1);
          mix[i * 2] += loop[position] * gain;
          mix[i * 2 + 1] += loop[right] * gain;
          if (++position == length) position = 0;
          if (++right == length) right = 0;
        }
        voice.position = position;
      }
      voice.gain = target;
      if (voice.removed) _voices.remove(entry.key);
    }
    final out = Int16List(frames * 2);
    final step = (level - _level) / frames;
    for (var i = 0; i < out.length; i++) {
      final gain = _level + step * (i ~/ 2 + 1);
      out[i] = (softLimit(mix[i]) * gain * 32767).round().clamp(-32767, 32767);
    }
    _level = level;
    return out;
  }
}
