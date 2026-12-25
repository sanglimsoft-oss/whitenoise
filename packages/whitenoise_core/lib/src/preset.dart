import 'dart:convert';

import 'mixer.dart';
import 'tone.dart';

/// A sound the user can pick.
class SoundItem {
  /// Describes a sound; [loopStartMs] and [loopEndMs] mark the repeated part.
  const SoundItem({
    required this.id,
    required this.category,
    required this.asset,
    this.loopStartMs = 0,
    this.loopEndMs,
    this.gainDb = 0,
  });

  /// Reads an item written by [toJson].
  factory SoundItem.fromJson(Map<String, Object?> json) {
    final item = SoundItem(
      id: _read<String>(json, 'id'),
      category: _read<String>(json, 'category'),
      asset: _read<String>(json, 'asset'),
      loopStartMs: _read<int?>(json, 'loopStartMs') ?? 0,
      loopEndMs: _read<int?>(json, 'loopEndMs'),
      gainDb: (_read<num?>(json, 'gainDb') ?? 0).toDouble(),
    );
    final end = item.loopEndMs;
    if (item.loopStartMs < 0 || (end != null && end <= item.loopStartMs)) {
      throw const FormatException('loop range is empty');
    }
    return item;
  }

  /// Stable identifier used by presets.
  final String id;

  /// Group shown in the list, for example `rain`.
  final String category;

  /// File or asset name.
  final String asset;

  /// Start of the repeated part in milliseconds.
  final int loopStartMs;

  /// End of the repeated part, or null for the end of the file.
  final int? loopEndMs;

  /// Loudness correction in decibels.
  final double gainDb;

  /// Returns a JSON-ready map.
  Map<String, Object?> toJson() => {
        'id': id,
        'category': category,
        'asset': asset,
        'loopStartMs': loopStartMs,
        if (loopEndMs != null) 'loopEndMs': loopEndMs,
        'gainDb': gainDb,
      };
}

/// One track of a [Preset]: a recorded sound or a generated tone.
class PresetTrack {
  /// A track that plays the sound [soundId].
  PresetTrack.sound(String this.soundId, {required this.volume})
      : toneHz = null,
        beatHz = 0 {
    _checkVolume(volume, 'volume');
  }

  /// A track that plays a tone at [toneHz] with a left/right [beatHz].
  PresetTrack.tone(double this.toneHz, {this.beatHz = 0, required this.volume})
      : soundId = null {
    _checkVolume(volume, 'volume');
    final hz = toneHz!;
    if (!(hz >= minToneHz && hz <= maxToneHz)) {
      throw ArgumentError.value(hz, 'toneHz');
    }
    if (beatHz != 0 && !(beatHz >= minBeatHz && beatHz <= maxBeatHz)) {
      throw ArgumentError.value(beatHz, 'beatHz');
    }
  }

  factory PresetTrack._fromJson(Map<String, Object?> json) {
    final volume = _read<num>(json, 'volume').toDouble();
    final sound = _read<String?>(json, 'soundId');
    if (sound != null) return PresetTrack.sound(sound, volume: volume);
    return PresetTrack.tone(
      _read<num>(json, 'toneHz').toDouble(),
      beatHz: (_read<num?>(json, 'beatHz') ?? 0).toDouble(),
      volume: volume,
    );
  }

  /// The [SoundItem.id], or null for a tone.
  final String? soundId;

  /// Tone frequency in hertz, or null for a recorded sound.
  final double? toneHz;

  /// Left/right difference in hertz; zero plays the same tone in both ears.
  final double beatHz;

  /// Slider position, 0..1.
  final double volume;

  /// Whether this track is generated.
  bool get isTone => toneHz != null;

  Map<String, Object?> _toJson() => {
        if (soundId != null) 'soundId': soundId,
        if (toneHz != null) 'toneHz': toneHz,
        if (beatHz != 0) 'beatHz': beatHz,
        'volume': volume,
      };
}

/// A saved mix.
class Preset {
  /// Creates a preset with one to [maxTracks] tracks.
  Preset({
    required this.name,
    required List<PresetTrack> tracks,
    this.master = 1,
    this.timerMinutes,
    this.fadeMinutes = 0,
  }) : tracks = List.unmodifiable(tracks) {
    if (tracks.isEmpty || tracks.length > maxTracks) {
      throw ArgumentError('a preset has 1 to $maxTracks tracks');
    }
    _checkVolume(master, 'master');
    final timer = timerMinutes;
    if (timer != null && (timer < 15 || timer > 120)) {
      throw ArgumentError.value(timer, 'timerMinutes');
    }
    if (fadeMinutes != 0 && (fadeMinutes < 5 || fadeMinutes > 30)) {
      throw ArgumentError.value(fadeMinutes, 'fadeMinutes');
    }
  }

  /// Parses text written by [encode]; throws [FormatException] when damaged.
  factory Preset.decode(String text) {
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw const FormatException('preset must be an object');
    }
    return Preset.fromJson(json);
  }

  /// Reads a preset written by [toJson]; unknown fields are ignored.
  factory Preset.fromJson(Map<String, Object?> json) {
    if (_read<int>(json, 'version') != 1) {
      throw const FormatException('unsupported preset version');
    }
    try {
      return Preset(
        name: _read<String>(json, 'name'),
        tracks: [
          for (final track in _read<List<Object?>>(json, 'tracks'))
            if (track is Map<String, Object?>)
              PresetTrack._fromJson(track)
            else
              throw const FormatException('track must be an object'),
        ],
        master: _read<num>(json, 'master').toDouble(),
        timerMinutes: _read<int?>(json, 'timerMinutes'),
        fadeMinutes: _read<int?>(json, 'fadeMinutes') ?? 0,
      );
    } on ArgumentError catch (error) {
      throw FormatException('invalid preset: $error');
    }
  }

  /// Name chosen by the user.
  final String name;

  /// The sounds in this mix.
  final List<PresetTrack> tracks;

  /// Master slider position, 0..1.
  final double master;

  /// Timer length in minutes, or null for endless play.
  final int? timerMinutes;

  /// Fade-out length in minutes; zero for none.
  final int fadeMinutes;

  /// Returns a copy with some values replaced.
  Preset copyWith({
    String? name,
    List<PresetTrack>? tracks,
    double? master,
    int? Function()? timerMinutes,
    int? fadeMinutes,
  }) =>
      Preset(
        name: name ?? this.name,
        tracks: tracks ?? this.tracks,
        master: master ?? this.master,
        timerMinutes: timerMinutes == null ? this.timerMinutes : timerMinutes(),
        fadeMinutes: fadeMinutes ?? this.fadeMinutes,
      );

  /// Returns a JSON-ready map.
  Map<String, Object?> toJson() => {
        'version': 1,
        'name': name,
        'tracks': [for (final track in tracks) track._toJson()],
        'master': master,
        if (timerMinutes != null) 'timerMinutes': timerMinutes,
        'fadeMinutes': fadeMinutes,
      };

  /// Returns the preset as JSON text.
  String encode() => jsonEncode(toJson());
}

void _checkVolume(double value, String name) {
  if (!(value >= 0 && value <= 1)) throw ArgumentError.value(value, name);
}

T _read<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) return value;
  throw FormatException('field "$key" is missing or has the wrong type');
}
