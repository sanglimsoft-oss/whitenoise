# whitenoise_core

Core logic of the SanglimSoft White Noise Tone app, in pure Dart with no dependencies.

- White, pink and brown noise
- Click-free loops from any recording
- A stereo tone generator (20–20,000 Hz) that glides between frequencies, with an optional left/right difference of 1–40 Hz
- A three-track mixer with a perceptual volume curve and a soft limiter
- A sleep timer with fade-out that is computed from timestamps
- Presets as JSON, and a 16-bit WAV writer

```dart
import 'dart:io';
import 'dart:math';

import 'package:whitenoise_core/whitenoise_core.dart';

void main() {
  final noise = NoiseGenerator(NoiseColor.pink, Random()).generate(44100 * 10);
  final loop = makeSeamlessLoop(noise, fadeFrames: 44100);
  File('pink.wav').writeAsBytesSync(encodeWav16(loop, sampleRate: 44100));
}
```

## Limits

- The package produces samples; playing them is up to your app.
- The pink filter is tuned for 44.1 kHz. Its slope is approximate.
- This is not a medical product and makes no health claims. Keep the volume low, especially with high-frequency tones.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
