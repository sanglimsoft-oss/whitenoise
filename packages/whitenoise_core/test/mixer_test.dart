import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

Float32List block(double value) => Float32List(4)..fillRange(0, 4, value);

void main() {
  test('volume curve', () {
    expect(sliderToGain(0), 0);
    expect(sliderToGain(0.5), 0.125);
    expect(sliderToGain(1), 1);
    expect(sliderToGain(1.5), 1);
    expect(gainToSlider(0.125), closeTo(0.5, 1e-12));
    expect(() => sliderToGain(double.nan), throwsArgumentError);
  });

  test('tones are capped', () {
    expect(trackGain(volume: 1, master: 1), 1);
    expect(trackGain(volume: 1, master: 1, isTone: true), 0.25);
    expect(trackGain(volume: 0.5, master: 0.5), 0.015625);
  });

  test('limiter is transparent below the knee and never passes one', () {
    expect(softLimit(0.8), 0.8);
    expect(softLimit(-0.3), -0.3);
    // 0.8 + 0.2 * (1 - e^-1)
    expect(softLimit(1), closeTo(0.926424, 1e-6));
    expect(softLimit(3), lessThanOrEqualTo(1));
    expect(softLimit(-3), greaterThanOrEqualTo(-1));
  });

  test('mix sums tracks', () {
    final out = mix([MixInput(block(0.5), 0.5), MixInput(block(-0.1), 1)]);
    expect(out[0], closeTo(0.15, 1e-6));
    expect(mix([]), isEmpty);
  });

  test('mix rejects bad input', () {
    final track = MixInput(block(0), 1);
    expect(() => mix([track, track, track, track]), throwsArgumentError);
    expect(
        () => mix([track, MixInput(Float32List(3), 1)]), throwsArgumentError);
  });
}
