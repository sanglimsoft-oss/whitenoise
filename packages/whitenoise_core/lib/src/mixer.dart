import 'dart:math' as math;
import 'dart:typed_data';

/// Most sounds that can play at once.
const int maxTracks = 3;

/// Highest gain a tone track reaches, about -12 dB.
///
/// Pure tones, above all high ones, feel louder and are harsher than noise
/// at the same level.
const double maxToneGain = 0.25;

/// Converts a slider [position] (0..1) to a linear gain.
///
/// The cubic curve is close to how loudness is perceived: half way sounds
/// roughly half as loud. Zero is true silence.
double sliderToGain(double position) {
  if (position.isNaN) throw ArgumentError.value(position, 'position');
  final p = position.clamp(0.0, 1.0);
  return p * p * p;
}

/// The inverse of [sliderToGain].
double gainToSlider(double gain) {
  if (gain.isNaN) throw ArgumentError.value(gain, 'gain');
  return math.pow(gain.clamp(0.0, 1.0), 1 / 3).toDouble();
}

/// Gain of one track after its slider, the master slider and the tone limit.
double trackGain({
  required double volume,
  required double master,
  bool isTone = false,
}) {
  final gain = sliderToGain(volume) * sliderToGain(master);
  return isTone ? gain * maxToneGain : gain;
}

/// Squeezes [sample] into -1..1 while leaving levels up to 0.8 untouched.
double softLimit(double sample) {
  const knee = 0.8;
  final level = sample.abs();
  if (level <= knee) return sample;
  final over = (level - knee) / (1 - knee);
  final limited = knee + (1 - knee) * (1 - math.exp(-over));
  return sample.isNegative ? -limited : limited;
}

/// One block of audio and the gain it is mixed with.
class MixInput {
  /// Pairs [samples] with a linear [gain].
  const MixInput(this.samples, this.gain);

  /// Interleaved samples; every input of one mix has the same length.
  final Float32List samples;

  /// Linear gain, usually from [trackGain].
  final double gain;
}

/// Sums [inputs] and applies [softLimit].
Float32List mix(List<MixInput> inputs) {
  if (inputs.isEmpty) return Float32List(0);
  if (inputs.length > maxTracks) {
    throw ArgumentError('at most $maxTracks tracks can be mixed');
  }
  final length = inputs.first.samples.length;
  if (inputs.any((input) => input.samples.length != length)) {
    throw ArgumentError('all tracks must have the same length');
  }
  final out = Float32List(length);
  for (var i = 0; i < length; i++) {
    var sum = 0.0;
    for (final input in inputs) {
      sum += input.samples[i] * input.gain;
    }
    out[i] = softLimit(sum);
  }
  return out;
}
