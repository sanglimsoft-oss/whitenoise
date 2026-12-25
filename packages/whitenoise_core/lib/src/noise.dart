import 'dart:math' as math;
import 'dart:typed_data';

/// Spectral shape of a synthesized noise.
enum NoiseColor {
  /// Equal power per hertz.
  white,

  /// Power falls by about 3 dB per octave.
  pink,

  /// Power falls by about 6 dB per octave.
  brown,
}

/// Generates noise samples in the range -1..1.
///
/// Filter state is kept between calls, so consecutive blocks join seamlessly.
/// The filter constants are tuned for 44.1 kHz and stay close at 48 kHz.
class NoiseGenerator {
  /// Creates a generator of [color] that draws from [random].
  NoiseGenerator(this.color, math.Random random) : _random = random;

  /// The spectral shape produced by this generator.
  final NoiseColor color;

  final math.Random _random;
  final Float64List _pink = Float64List(7);
  double _brown = 0;

  /// Returns the next [length] samples.
  Float32List generate(int length) {
    RangeError.checkNotNegative(length, 'length');
    final out = Float32List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _next().clamp(-1.0, 1.0);
    }
    return out;
  }

  double _next() {
    final white = _random.nextDouble() * 2 - 1;
    return switch (color) {
      NoiseColor.white => white,
      NoiseColor.pink => _nextPink(white),
      NoiseColor.brown => _nextBrown(white),
    };
  }

  // Paul Kellet's refined filter: a sum of one-pole low-passes whose corner
  // frequencies are spread so the total slope approximates -3 dB per octave.
  double _nextPink(double white) {
    final b = _pink;
    b[0] = 0.99886 * b[0] + white * 0.0555179;
    b[1] = 0.99332 * b[1] + white * 0.0750759;
    b[2] = 0.96900 * b[2] + white * 0.1538520;
    b[3] = 0.86650 * b[3] + white * 0.3104856;
    b[4] = 0.55000 * b[4] + white * 0.5329522;
    b[5] = -0.7616 * b[5] - white * 0.0168980;
    final sum = b[0] + b[1] + b[2] + b[3] + b[4] + b[5] + b[6] + white * 0.5362;
    b[6] = white * 0.115926;
    return sum * 0.11;
  }

  // The leak keeps the running sum from drifting away from zero.
  double _nextBrown(double white) {
    _brown = (_brown + 0.02 * white) / 1.02;
    return _brown * 3.5;
  }
}
