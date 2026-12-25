import 'dart:math' as math;
import 'dart:typed_data';

import 'loop.dart';
import 'noise.dart';
import 'sounds.dart';

/// Length of one synthesized loop in seconds.
const int loopSeconds = 32;

/// Level every loop is normalized to, about -18 dB RMS.
const double loopRms = 0.125;

/// Renders [sound] as a mono loop of [seconds] that repeats without a seam.
///
/// Noise beds are crossfaded into themselves, slow changes complete whole
/// cycles within the loop and single events wrap around its end. The same
/// [seed] always gives the same samples.
Float32List synthesizeSound(
  Sound sound, {
  int sampleRate = 44100,
  int seconds = loopSeconds,
  int seed = 1,
}) {
  final s = _Synth(sampleRate, seconds, seed + sound.index);
  switch (sound) {
    case Sound.white:
      s.add(s.noise(NoiseColor.white), 1);
    case Sound.pink:
      s.add(s.noise(NoiseColor.pink), 1);
    case Sound.brown:
      s.add(s.noise(NoiseColor.brown), 1);
    case Sound.heavyRain:
      s.add(s.noise(NoiseColor.pink, highPass: 400), 1);
      s.add(s.noise(NoiseColor.brown, lowPass: 500), 0.5);
      s.drops(perSecond: 260, lowHz: 1200, highHz: 6000, level: 0.35);
    case Sound.drizzle:
      s.add(s.noise(NoiseColor.pink, highPass: 1500), 0.25);
      s.drops(perSecond: 45, lowHz: 1800, highHz: 7000, level: 0.5);
    case Sound.tentRain:
      s.add(s.noise(NoiseColor.pink, lowPass: 1400), 0.55);
      s.drops(perSecond: 70, lowHz: 250, highHz: 900, level: 0.6, ms: 18);
      s.drops(perSecond: 90, lowHz: 1000, highHz: 2600, level: 0.2);
    case Sound.thunderRain:
      s.add(s.noise(NoiseColor.pink, highPass: 300), 0.7);
      s.drops(perSecond: 180, lowHz: 1000, highHz: 5000, level: 0.3);
      final rumble = s.noise(NoiseColor.brown, lowPass: 180);
      s.add(rumble, 4, envelope: (t) => _burst(t, 0.18, 0.015, 0.09));
      s.add(rumble, 2.5, envelope: (t) => _burst(t, 0.64, 0.04, 0.12));
    case Sound.waves:
      // Four waves per loop, each with its own strength.
      double swell(double t) {
        final x = (t * 4) % 1;
        final rise = x < 0.6
            ? math.pow(x / 0.6, 2).toDouble()
            : math.pow(1 - (x - 0.6) / 0.4, 1.5).toDouble();
        return rise * (0.8 + 0.2 * math.sin(2 * math.pi * t + 1));
      }

      s.add(s.noise(NoiseColor.brown), 1,
          envelope: (t) => 0.25 + 0.75 * swell(t));
      s.add(s.noise(NoiseColor.pink, highPass: 900), 0.8,
          envelope: (t) => math.pow(swell((t + 0.985) % 1), 3).toDouble());
    case Sound.fan:
      final blades = s.cycles(17);
      s.add(s.noise(NoiseColor.brown, lowPass: 900), 1,
          envelope: (t) => 1 + 0.12 * math.sin(2 * math.pi * blades * t));
      s.add(s.noise(NoiseColor.pink, lowPass: 2500), 0.35);
      s.hum(96, 0.035);
      s.hum(192, 0.015);
    case Sound.campfire:
      s.add(s.noise(NoiseColor.brown, lowPass: 350), 0.6,
          envelope: (t) => 1 + 0.25 * math.sin(2 * math.pi * 7 * t));
      s.add(s.noise(NoiseColor.pink, highPass: 2000), 0.06);
      s.crackles(perSecond: 9, level: 0.5);
      s.drops(perSecond: 0.8, lowHz: 300, highHz: 1100, level: 0.9, ms: 12);
    case Sound.forestNight:
      s.add(s.noise(NoiseColor.pink, lowPass: 700), 0.4,
          envelope: (t) => 0.7 + 0.3 * math.sin(2 * math.pi * 3 * t));
      s.cricket(hz: 4300, everySeconds: 0.8, level: 0.07);
      s.cricket(hz: 3650, everySeconds: 1.45, level: 0.04);
      for (final at in [5.0, 5.7, 21.0, 21.7]) {
        s.tone(at * seconds / 32, 0.45, 390, 370, 0.18);
      }
    case Sound.crickets:
      s.add(s.noise(NoiseColor.pink, lowPass: 500), 0.12);
      s.cricket(hz: 4500, everySeconds: 0.64, level: 0.16);
      s.cricket(hz: 3900, everySeconds: 0.9, level: 0.11);
      s.cricket(hz: 5100, everySeconds: 1.33, level: 0.06);
    case Sound.stream:
      s.add(s.noise(NoiseColor.pink, highPass: 500, lowPass: 3500), 0.55);
      s.bubbles(perSecond: 38, lowHz: 500, highHz: 1900, level: 0.14);
    case Sound.waterfall:
      s.add(s.noise(NoiseColor.white, lowPass: 2600), 0.7);
      s.add(s.noise(NoiseColor.brown), 1);
    case Sound.underwater:
      s.add(s.noise(NoiseColor.brown, lowPass: 260), 1,
          envelope: (t) => 0.8 + 0.2 * math.sin(2 * math.pi * 5 * t));
      s.bubbles(perSecond: 2.5, lowHz: 200, highHz: 700, level: 0.12);
    case Sound.wind:
      s.add(s.noise(NoiseColor.pink, highPass: 150, lowPass: 600), 1,
          envelope: (t) => 0.55 + 0.45 * math.sin(2 * math.pi * 3 * t));
      s.add(s.noise(NoiseColor.pink, highPass: 500, lowPass: 1400), 0.7,
          envelope: (t) => math.pow(math.sin(math.pi * 5 * t), 4).toDouble());
    case Sound.purr:
      final pulses = s.cycles(25);
      final breaths = s.cycles(0.34);
      s.add(s.noise(NoiseColor.brown, lowPass: 420), 1, envelope: (t) {
        final pulse = math.pow(math.sin(math.pi * pulses * t), 6).toDouble();
        final breath = 0.55 + 0.45 * math.sin(2 * math.pi * breaths * t);
        return (0.08 + pulse) * breath;
      });
    case Sound.clock:
      s.add(s.noise(NoiseColor.pink, lowPass: 900), 0.02);
      for (var i = 0; i < seconds; i++) {
        final tick = i.isEven;
        s.tone(i + 0.0, 0.025, tick ? 2100 : 1600, tick ? 1900 : 1450, 0.5);
      }
    case Sound.airplane:
      s.add(s.noise(NoiseColor.brown, lowPass: 700), 1);
      s.add(s.noise(NoiseColor.pink, highPass: 300, lowPass: 2000), 0.2);
      s.hum(110, 0.02);
      s.hum(166, 0.012);
    case Sound.train:
      s.add(s.noise(NoiseColor.brown, lowPass: 450), 1,
          envelope: (t) => 0.85 + 0.15 * math.sin(2 * math.pi * 9 * t));
      s.add(s.noise(NoiseColor.pink, lowPass: 1600), 0.15);
      // Two pairs of wheels over a rail joint every 1.6 seconds.
      for (var joint = 0; joint < (seconds / 1.6).floor(); joint++) {
        for (final offset in [0.0, 0.17, 0.62, 0.79]) {
          s.tone(joint * 1.6 + offset, 0.07, 190, 90, 0.3);
          s.tone(joint * 1.6 + offset, 0.02, 1300, 900, 0.07);
        }
      }
  }
  return s.finish();
}

// A rumble that rises quickly at [at] (0..1 of the loop) and dies away.
double _burst(double t, double at, double attack, double decay) {
  final since = (t - at + 1) % 1;
  if (since < attack) return since / attack;
  final tail = (since - attack) / decay;
  return tail > 6 ? 0 : math.exp(-tail);
}

class _Synth {
  _Synth(this.sampleRate, this.seconds, int seed)
      : random = math.Random(seed),
        out = Float32List(sampleRate * seconds);

  final int sampleRate;
  final int seconds;
  final math.Random random;
  final Float32List out;

  int get length => out.length;

  /// Whole number of cycles per loop closest to [hz].
  int cycles(double hz) => math.max(1, (hz * seconds).round());

  /// A seamless noise bed with an RMS of 0.2 before mixing.
  Float32List noise(NoiseColor color, {double? lowPass, double? highPass}) {
    final fade = sampleRate ~/ 2;
    final warmUp = sampleRate ~/ 4;
    var samples = NoiseGenerator(color, random).generate(
      warmUp + length + fade,
    );
    // Twice each, for a slope steep enough to colour the sound.
    for (var pass = 0; pass < 2; pass++) {
      if (lowPass != null) _lowPass(samples, lowPass);
      if (highPass != null) _highPass(samples, highPass);
    }
    samples = makeSeamlessLoop(
      Float32List.sublistView(samples, warmUp),
      fadeFrames: fade,
    );
    final rms = _rms(samples);
    if (rms > 0) {
      for (var i = 0; i < samples.length; i++) {
        samples[i] *= 0.2 / rms;
      }
    }
    return samples;
  }

  /// Adds [bed], shaped by [envelope] of the loop position 0..1.
  void add(Float32List bed, double gain, {double Function(double)? envelope}) {
    var level = gain;
    for (var i = 0; i < length; i++) {
      if (envelope != null && i % 32 == 0) {
        level = gain * envelope(i / length);
      }
      out[i] += bed[i] * level;
    }
  }

  /// A steady sine at about [hz].
  void hum(double hz, double level) {
    final n = cycles(hz);
    for (var i = 0; i < length; i++) {
      out[i] += math.sin(2 * math.pi * n * i / length) * level;
    }
  }

  /// A short sine sliding from [fromHz] to [toHz], wrapping around the end.
  void tone(
    double at,
    double duration,
    double fromHz,
    double toHz,
    double level,
  ) {
    final start = (at * sampleRate).round();
    final frames = math.max(2, (duration * sampleRate).round());
    var phase = 0.0;
    for (var i = 0; i < frames; i++) {
      final x = i / frames;
      phase += (fromHz + (toHz - fromHz) * x) / sampleRate;
      final envelope = math.min(1.0, x * 12) * (1 - x) * (1 - x);
      out[(start + i) % length] +=
          math.sin(2 * math.pi * phase) * envelope * level;
    }
  }

  /// Water drops: many tiny decaying pings.
  void drops({
    required double perSecond,
    required double lowHz,
    required double highHz,
    required double level,
    double ms = 6,
  }) {
    for (var n = 0; n < (perSecond * seconds).round(); n++) {
      final hz = lowHz + random.nextDouble() * (highHz - lowHz);
      final loud = level * math.pow(random.nextDouble(), 3);
      tone(random.nextDouble() * seconds, ms / 1000, hz, hz * 0.7, loud);
    }
  }

  /// Bubbles: short pings that rise in pitch.
  void bubbles({
    required double perSecond,
    required double lowHz,
    required double highHz,
    required double level,
  }) {
    for (var n = 0; n < (perSecond * seconds).round(); n++) {
      final hz = lowHz + random.nextDouble() * (highHz - lowHz);
      tone(
        random.nextDouble() * seconds,
        0.02 + random.nextDouble() * 0.05,
        hz,
        hz * 1.4,
        level * random.nextDouble(),
      );
    }
  }

  /// Burning wood: clicks of noise that tend to come in groups.
  void crackles({required double perSecond, required double level}) {
    for (var n = 0; n < (perSecond * seconds).round(); n++) {
      var at = random.nextInt(length);
      final group = 1 + random.nextInt(3);
      for (var g = 0; g < group; g++) {
        final frames = 20 + random.nextInt(sampleRate ~/ 250);
        final loud = level * math.pow(random.nextDouble(), 2);
        for (var i = 0; i < frames; i++) {
          out[(at + i) % length] +=
              (random.nextDouble() * 2 - 1) * loud * math.exp(-6 * i / frames);
        }
        at += frames + random.nextInt(sampleRate ~/ 30);
      }
    }
  }

  /// A cricket that chirps in three pulses about every [everySeconds].
  void cricket({
    required double hz,
    required double everySeconds,
    required double level,
  }) {
    final count = math.max(1, (seconds / everySeconds).round());
    for (var n = 0; n < count; n++) {
      final at = (n + random.nextDouble() * 0.15) * seconds / count;
      for (var pulse = 0; pulse < 3; pulse++) {
        tone(at + pulse * 0.055, 0.04, hz, hz, level);
      }
    }
  }

  Float32List finish() {
    final rms = _rms(out);
    var peak = 0.0;
    for (final sample in out) {
      peak = math.max(peak, sample.abs());
    }
    if (rms == 0) return out;
    // Sparse sounds are limited by their peaks rather than their average.
    final gain = math.min(loopRms / rms, 0.9 / peak);
    for (var i = 0; i < length; i++) {
      out[i] *= gain;
    }
    return out;
  }

  void _lowPass(Float32List samples, double hz) {
    final a = 1 - math.exp(-2 * math.pi * hz / sampleRate);
    var y = 0.0;
    for (var i = 0; i < samples.length; i++) {
      y += (samples[i] - y) * a;
      samples[i] = y;
    }
  }

  void _highPass(Float32List samples, double hz) {
    final a = 1 - math.exp(-2 * math.pi * hz / sampleRate);
    var y = 0.0;
    for (var i = 0; i < samples.length; i++) {
      y += (samples[i] - y) * a;
      samples[i] -= y;
    }
  }

  static double _rms(Float32List samples) {
    var sum = 0.0;
    for (final sample in samples) {
      sum += sample * sample;
    }
    return math.sqrt(sum / samples.length);
  }
}
