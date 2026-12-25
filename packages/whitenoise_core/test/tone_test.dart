import 'dart:math' as math;

import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

int risingZeroCrossings(List<double> x) {
  var count = 0;
  for (var i = 1; i < x.length; i++) {
    if (x[i - 1] < 0 && x[i] >= 0) count++;
  }
  return count;
}

void main() {
  test('left and right carry the base and the shifted frequency', () {
    final tone = ToneGenerator(sampleRate: 48000, frequency: 200, beatHz: 10);
    final x = tone.generate(48000);
    final left = [for (var i = 0; i < x.length; i += 2) x[i]];
    final right = [for (var i = 1; i < x.length; i += 2) x[i]];
    expect(risingZeroCrossings(left), closeTo(200, 1));
    expect(risingZeroCrossings(right), closeTo(210, 1));
  });

  test('a frequency jump does not click', () {
    final tone = ToneGenerator(sampleRate: 48000, frequency: 100);
    final before = tone.generate(4801);
    tone.setFrequency(400);
    final after = tone.generate(4800);
    final joined = [...before, ...after];
    var largest = 0.0;
    for (var i = 2; i < joined.length; i += 2) {
      largest = math.max(largest, (joined[i] - joined[i - 2]).abs());
    }
    // The steepest step of a 400 Hz sine at 48 kHz is 2*pi*400/48000.
    expect(largest, lessThan(2 * math.pi * 400 / 48000 + 1e-3));
  });

  test('starts silent and reaches the requested gain', () {
    final tone = ToneGenerator(sampleRate: 48000, frequency: 1000, gain: 0.5);
    final x = tone.generate(48000);
    expect(x.first, 0);
    expect(x.skip(48000).reduce(math.max), closeTo(0.5, 0.01));
    tone.setGain(0);
    tone.generate(48000);
    expect(tone.generate(100).every((v) => v.abs() < 1e-6), isTrue);
  });

  test('phase error over eight hours stays far below one cycle', () {
    // 60 s are generated; rounding error grows at most linearly with frames.
    final tone = ToneGenerator(
      sampleRate: 48000,
      frequency: 432.1,
      glide: Duration.zero,
    );
    for (var i = 0; i < 60; i++) {
      tone.generate(48000);
    }
    const cycles = 432.1 * 60;
    var error = (tone.leftPhase - (cycles - cycles.floor())).abs();
    error = math.min(error, 1 - error);
    expect(error * 480, lessThan(0.01));
  });

  test('rejects values outside the audible and beat ranges', () {
    ToneGenerator make(double hz, [double beat = 0]) =>
        ToneGenerator(sampleRate: 48000, frequency: hz, beatHz: beat);
    expect(() => make(19.9), throwsRangeError);
    expect(() => make(20001), throwsRangeError);
    expect(() => make(double.nan), throwsRangeError);
    expect(() => make(200, 0.5), throwsRangeError);
    expect(() => make(200, 41), throwsRangeError);
    expect(
      () => ToneGenerator(sampleRate: 32000, frequency: 16000),
      throwsRangeError,
    );
    expect(make(20000, 40).beatHz, closeTo(40, 1e-9));
  });
}
