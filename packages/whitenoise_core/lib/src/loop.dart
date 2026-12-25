import 'dart:math' as math;
import 'dart:typed_data';

/// Turns interleaved [samples] into a clip that repeats without a click.
///
/// The last [fadeFrames] frames are blended into the first ones with an
/// equal-power crossfade and then removed, so the result is [fadeFrames]
/// shorter than the input. Suited to uncorrelated material such as noise or
/// rain; correlated material can get up to 3 dB louder in the blend.
Float32List makeSeamlessLoop(
  Float32List samples, {
  required int fadeFrames,
  int channels = 1,
}) {
  if (channels < 1) throw ArgumentError.value(channels, 'channels');
  if (samples.length % channels != 0) {
    throw ArgumentError('samples must hold whole frames');
  }
  final frames = samples.length ~/ channels;
  if (fadeFrames < 0 || fadeFrames * 2 > frames) {
    throw RangeError.range(fadeFrames, 0, frames ~/ 2, 'fadeFrames');
  }
  final outFrames = frames - fadeFrames;
  final out = Float32List.fromList(
    Float32List.sublistView(samples, 0, outFrames * channels),
  );
  for (var f = 0; f < fadeFrames; f++) {
    final angle = f / fadeFrames * math.pi / 2;
    final fadeIn = math.sin(angle);
    final fadeOut = math.cos(angle);
    for (var c = 0; c < channels; c++) {
      final head = samples[f * channels + c];
      final tail = samples[(outFrames + f) * channels + c];
      out[f * channels + c] = (head * fadeIn + tail * fadeOut).clamp(-1.0, 1.0);
    }
  }
  return out;
}
