import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

const rate = 44100;

/// Average power around [hz], from many Goertzel windows.
double bandPower(Float32List x, double hz) {
  const window = 4096;
  final bin = (hz * window / rate).round();
  var total = 0.0;
  for (var k = bin - 2; k <= bin + 2; k++) {
    final coeff = 2 * math.cos(2 * math.pi * k / window);
    for (var start = 0; start + window <= x.length; start += window) {
      var s1 = 0.0, s2 = 0.0;
      for (var i = 0; i < window; i++) {
        final hann = 0.5 - 0.5 * math.cos(2 * math.pi * i / window);
        final s0 = x[start + i] * hann + coeff * s1 - s2;
        s2 = s1;
        s1 = s0;
      }
      total += s1 * s1 + s2 * s2 - coeff * s1 * s2;
    }
  }
  return total;
}

double slopePerOctave(NoiseColor color) {
  final x = NoiseGenerator(color, math.Random(7)).generate(rate * 12);
  final db = 10 * math.log(bandPower(x, 4000) / bandPower(x, 250)) / math.ln10;
  return db / 4;
}

void main() {
  test('spectral slopes match the noise color', () {
    expect(slopePerOctave(NoiseColor.white), closeTo(0, 0.5));
    expect(slopePerOctave(NoiseColor.pink), closeTo(-3, 0.5));
    expect(slopePerOctave(NoiseColor.brown), closeTo(-6, 0.7));
  });

  for (final color in NoiseColor.values) {
    test('$color is repeatable, bounded and centered', () {
      final a = NoiseGenerator(color, math.Random(1)).generate(rate);
      final b = NoiseGenerator(color, math.Random(1)).generate(rate);
      expect(a, b);
      expect(a.every((v) => v >= -1 && v <= 1), isTrue);
      expect(a.reduce((x, y) => x + y) / a.length, closeTo(0, 0.1));
    });

    test('$color blocks continue where the last one ended', () {
      final whole = NoiseGenerator(color, math.Random(3)).generate(100);
      final parts = NoiseGenerator(color, math.Random(3));
      expect([...parts.generate(40), ...parts.generate(60)], whole);
    });
  }

  test('rejects a negative length', () {
    final generator = NoiseGenerator(NoiseColor.white, math.Random(1));
    expect(generator.generate(0), isEmpty);
    expect(() => generator.generate(-1), throwsRangeError);
  });

  group('makeSeamlessLoop', () {
    test('the wrap continues the original signal', () {
      final ramp = Float32List.fromList([for (var i = 0; i < 10; i++) i / 10]);
      final loop = makeSeamlessLoop(ramp, fadeFrames: 4);
      expect(loop.length, 6);
      // Frame 6 followed frame 5 in the input and now follows it in the loop.
      expect(loop.first, ramp[6]);
      expect(loop.last, ramp[5]);
      expect(loop[4], ramp[4]);
    });

    test('blends channels separately', () {
      final stereo = Float32List.fromList([
        for (var i = 0; i < 8; i++) ...[0.5, -0.25],
      ]);
      final loop = makeSeamlessLoop(stereo, fadeFrames: 2, channels: 2);
      expect(loop.length, 12);
      // cos 45 + sin 45 = 1.41421
      expect(loop[2], closeTo(0.70711, 1e-5));
      expect(loop[3], closeTo(-0.35355, 1e-5));
    });

    test('rejects bad sizes', () {
      final x = Float32List(10);
      expect(() => makeSeamlessLoop(x, fadeFrames: 6), throwsRangeError);
      expect(
        () => makeSeamlessLoop(x, fadeFrames: 1, channels: 3),
        throwsArgumentError,
      );
      expect(makeSeamlessLoop(x, fadeFrames: 0).length, 10);
    });
  });
}
