import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

void main() {
  final preset = Preset(
    name: '비 오는 밤',
    tracks: [
      PresetTrack.sound('rain', volume: 0.7),
      PresetTrack.tone(180, beatHz: 6, volume: 0.2),
    ],
    master: 0.9,
    timerMinutes: 45,
    fadeMinutes: 10,
  );

  test('preset survives a round trip', () {
    final copy = Preset.decode(preset.encode());
    expect(copy.toJson(), preset.toJson());
    expect(copy.tracks[1].isTone, isTrue);
    expect(copy.tracks[0].soundId, 'rain');
  });

  test('copyWith can clear the timer', () {
    expect(preset.copyWith(name: 'a').timerMinutes, 45);
    expect(preset.copyWith(timerMinutes: () => null).timerMinutes, isNull);
  });

  test('unknown fields are ignored and damage is reported', () {
    final json = preset.toJson();
    expect(Preset.fromJson({...json, 'new': 1}).name, preset.name);
    for (final bad in [
      {...json, 'version': 2},
      {...json, 'tracks': <Object?>[]},
      {
        ...json,
        'tracks': <Object?>[1]
      },
      {...json, 'master': 3},
      {...json, 'name': 5},
      {...json, 'timerMinutes': 7},
    ]) {
      expect(() => Preset.fromJson(bad), throwsFormatException);
    }
    expect(() => Preset.decode('{'), throwsFormatException);
    expect(() => Preset.decode('[]'), throwsFormatException);
  });

  test('sound item round trip and range check', () {
    const item = SoundItem(
      id: 'waves',
      category: 'water',
      asset: 'waves.m4a',
      loopStartMs: 100,
      loopEndMs: 9000,
      gainDb: -2,
    );
    expect(SoundItem.fromJson(item.toJson()).toJson(), item.toJson());
    expect(
      () => SoundItem.fromJson({...item.toJson(), 'loopEndMs': 100}),
      throwsFormatException,
    );
  });

  test('wav header and samples', () {
    final bytes = encodeWav16(
      Float32List.fromList([0, 1, -1, 2]),
      sampleRate: 44100,
      channels: 2,
    );
    final data = ByteData.sublistView(bytes);
    expect(bytes.length, 52);
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(data.getUint32(4, Endian.little), 44);
    expect(data.getUint32(28, Endian.little), 176400);
    expect(data.getUint32(40, Endian.little), 8);
    expect(
      [for (var i = 0; i < 4; i++) data.getInt16(44 + i * 2, Endian.little)],
      [0, 32767, -32767, 32767],
    );
    expect(
      () => encodeWav16(Float32List(3), sampleRate: 44100, channels: 2),
      throwsArgumentError,
    );
  });
}
