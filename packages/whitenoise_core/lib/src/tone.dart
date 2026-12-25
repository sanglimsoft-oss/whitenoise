import 'dart:math' as math;
import 'dart:typed_data';

/// Lowest frequency a [ToneGenerator] accepts, in hertz.
const double minToneHz = 20;

/// Highest frequency a [ToneGenerator] accepts, in hertz.
const double maxToneHz = 20000;

/// Smallest left/right difference for a two-tone signal, in hertz.
const double minBeatHz = 1;

/// Largest left/right difference for a two-tone signal, in hertz.
const double maxBeatHz = 40;

/// A continuous stereo sine generator.
///
/// Frequency and gain changes glide over [glide], and phase is carried over,
/// so moving a slider does not click. With a [beatHz] above zero the left ear
/// hears the base frequency and the right ear hears base + beat.
class ToneGenerator {
  /// Creates a silent-to-[gain] generator at [frequency] hertz.
  ToneGenerator({
    required this.sampleRate,
    required double frequency,
    double beatHz = 0,
    double gain = 1,
    this.glide = const Duration(milliseconds: 30),
  }) {
    if (sampleRate < 8000) throw ArgumentError.value(sampleRate, 'sampleRate');
    _set(frequency, beatHz);
    _checkGain(gain);
    _left = _targetLeft;
    _right = _targetRight;
    _targetGain = gain;
  }

  /// Samples per second for each channel.
  final int sampleRate;

  /// Time constant of frequency and gain changes.
  final Duration glide;

  double _targetLeft = 0;
  double _targetRight = 0;
  double _left = 0;
  double _right = 0;
  double _gain = 0;
  double _targetGain = 0;
  double _phaseLeft = 0;
  double _phaseRight = 0;

  /// Base frequency in hertz that the generator is moving to.
  double get frequency => _targetLeft;

  /// Difference between the right and left channel in hertz.
  double get beatHz => _targetRight - _targetLeft;

  /// Left phase in cycles, 0..1.
  double get leftPhase => _phaseLeft;

  /// Moves to a new [frequency] and, optionally, a new [beatHz].
  void setFrequency(double frequency, {double? beatHz}) =>
      _set(frequency, beatHz ?? this.beatHz);

  /// Moves to a new [gain] between 0 and 1.
  void setGain(double gain) {
    _checkGain(gain);
    _targetGain = gain;
  }

  /// Returns the next [frames] frames as interleaved stereo samples.
  Float32List generate(int frames) {
    RangeError.checkNotNegative(frames, 'frames');
    final out = Float32List(frames * 2);
    final glideFrames = glide.inMicroseconds * sampleRate / 1e6;
    final step = glideFrames <= 1 ? 1.0 : 1 - math.exp(-1 / glideFrames);
    for (var i = 0; i < frames; i++) {
      _left += (_targetLeft - _left) * step;
      _right += (_targetRight - _right) * step;
      _gain += (_targetGain - _gain) * step;
      out[i * 2] = math.sin(2 * math.pi * _phaseLeft) * _gain;
      out[i * 2 + 1] = math.sin(2 * math.pi * _phaseRight) * _gain;
      // Wrapping each frame keeps the phase small, so precision does not
      // degrade during an all-night session.
      _phaseLeft = _wrap(_phaseLeft + _left / sampleRate);
      _phaseRight = _wrap(_phaseRight + _right / sampleRate);
    }
    return out;
  }

  void _set(double frequency, double beat) {
    if (!(frequency >= minToneHz && frequency <= maxToneHz)) {
      throw RangeError('frequency must be $minToneHz..$maxToneHz Hz');
    }
    if (beat != 0 && !(beat >= minBeatHz && beat <= maxBeatHz)) {
      throw RangeError('beatHz must be 0 or $minBeatHz..$maxBeatHz Hz');
    }
    if (frequency + beat >= sampleRate / 2) {
      throw RangeError('frequency must stay below half the sample rate');
    }
    _targetLeft = frequency;
    _targetRight = frequency + beat;
  }

  static double _wrap(double phase) => phase >= 1 ? phase - 1 : phase;

  static void _checkGain(double gain) {
    if (!(gain >= 0 && gain <= 1)) throw RangeError('gain must be 0..1');
  }
}
