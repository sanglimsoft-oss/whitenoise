import 'dart:typed_data';

/// Encodes interleaved [samples] as a 16-bit PCM WAV file.
Uint8List encodeWav16(
  Float32List samples, {
  required int sampleRate,
  int channels = 1,
}) {
  if (sampleRate < 1) throw ArgumentError.value(sampleRate, 'sampleRate');
  if (channels < 1 || samples.length % channels != 0) {
    throw ArgumentError.value(channels, 'channels');
  }
  final dataSize = samples.length * 2;
  final bytes = ByteData(44 + dataSize);
  void tag(int offset, String text) {
    for (var i = 0; i < 4; i++) {
      bytes.setUint8(offset + i, text.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  bytes.setUint32(4, 36 + dataSize, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, channels, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * channels * 2, Endian.little);
  bytes.setUint16(32, channels * 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final value = samples[i].isNaN ? 0.0 : samples[i].clamp(-1.0, 1.0);
    bytes.setInt16(44 + i * 2, (value * 32767).round(), Endian.little);
  }
  return bytes.buffer.asUint8List();
}
