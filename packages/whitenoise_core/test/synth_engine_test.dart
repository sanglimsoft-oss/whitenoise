import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

double rms(Float32List s) {
  var sum = 0.0;
  for (final v in s) {
    sum += v * v;
  }
  return math.sqrt(sum / s.length);
}

void main() {
  test('every sound is audible, bounded and joins at the seam', () {
    for (final sound in Sound.values) {
      final loop = synthesizeSound(sound, seconds: 4);
      expect(loop.length, 4 * 44100, reason: sound.name);
      expect(rms(loop), greaterThan(0.005), reason: sound.name);
      var peak = 0.0;
      var step = 0.0;
      for (var i = 0; i < loop.length; i++) {
        peak = math.max(peak, loop[i].abs());
        if (i > 0) step = math.max(step, (loop[i] - loop[i - 1]).abs());
      }
      expect(peak, lessThanOrEqualTo(0.901), reason: sound.name);
      expect(
        (loop.first - loop.last).abs(),
        lessThanOrEqualTo(step),
        reason: sound.name,
      );
    }
  });

  test('synthesis is repeatable and ids resolve', () {
    expect(
      synthesizeSound(Sound.heavyRain, seconds: 1),
      synthesizeSound(Sound.heavyRain, seconds: 1),
    );
    expect(Sound.byId('waves'), Sound.waves);
    expect(Sound.byId('nope'), isNull);
    expect(Sound.values.where((s) => s.group == SoundGroup.basic).length, 8);
    expect(Sound.values.length, 20);
  });

  group('engine', () {
    final flat = Float32List.fromList(List.filled(100, 0.5));

    test('ramps in, loops and ramps out', () {
      final engine = MixEngine()..setLoop('a', flat, volume: 1);
      final first = engine.render(1000);
      expect(first.first.abs(), lessThan(100));
      expect(first.last, closeTo(16384, 2));
      expect(engine.render(1000).every((v) => (v - 16384).abs() <= 1), isTrue);
      expect(engine.render(1000, level: 0).last, 0);
      engine.remove('a');
      engine.render(10);
      expect(engine.keys, isEmpty);
    });

    test('a two-tone signal differs between the ears and stays capped', () {
      final engine = MixEngine()..setTone(200, beatHz: 10, volume: 1);
      engine.render(4410);
      final block = engine.render(44100);
      var left = 0, right = 0, peak = 0;
      for (var i = 2; i < block.length; i += 2) {
        if (block[i - 2] < 0 && block[i] >= 0) left++;
        if (block[i - 1] < 0 && block[i + 1] >= 0) right++;
        peak = math.max(peak, block[i].abs());
      }
      expect(left, closeTo(200, 1));
      expect(right, closeTo(210, 1));
      expect(peak, lessThanOrEqualTo((maxToneGain * 32767).round()));
    });

    test('master at zero is silent', () {
      final engine = MixEngine()
        ..master = 0
        ..setLoop('a', flat, volume: 1, stereo: true);
      expect(engine.render(500).every((v) => v == 0), isTrue);
    });
  });
}
