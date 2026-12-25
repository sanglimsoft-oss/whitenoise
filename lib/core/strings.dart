import 'package:flutter/material.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

extension Strings on BuildContext {
  bool get isKorean => Localizations.localeOf(this).languageCode == 'ko';

  /// The text of the current language.
  String t(String en, String ko) => isKorean ? ko : en;
}

const _sounds = <Sound, (String, String, IconData)>{
  Sound.white: ('White noise', '화이트', Icons.grain),
  Sound.pink: ('Pink noise', '핑크', Icons.blur_on),
  Sound.brown: ('Brown noise', '브라운', Icons.circle),
  Sound.heavyRain: ('Heavy rain', '폭우', Icons.umbrella),
  Sound.waves: ('Waves', '파도', Icons.waves),
  Sound.fan: ('Fan', '선풍기', Icons.toys),
  Sound.campfire: ('Campfire', '모닥불', Icons.local_fire_department),
  Sound.forestNight: ('Forest night', '숲밤', Icons.park),
  Sound.drizzle: ('Drizzle', '가는 비', Icons.water_drop),
  Sound.tentRain: ('Rain on a tent', '텐트 빗소리', Icons.cabin),
  Sound.thunderRain: ('Thunderstorm', '천둥비', Icons.thunderstorm),
  Sound.stream: ('Stream', '시냇물', Icons.water),
  Sound.waterfall: ('Waterfall', '폭포', Icons.shower),
  Sound.underwater: ('Underwater', '물속', Icons.scuba_diving),
  Sound.wind: ('Wind', '바람', Icons.air),
  Sound.crickets: ('Crickets', '귀뚜라미', Icons.nightlight_outlined),
  Sound.purr: ('Cat purring', '고양이 골골', Icons.pets),
  Sound.clock: ('Ticking clock', '시계 초침', Icons.watch_later_outlined),
  Sound.airplane: ('Airplane cabin', '기내', Icons.flight),
  Sound.train: ('Train ride', '기차', Icons.train),
};

const toneIcon = Icons.graphic_eq;

IconData soundIcon(Sound sound) => _sounds[sound]!.$3;

String soundName(Sound sound, {required bool korean}) =>
    korean ? _sounds[sound]!.$2 : _sounds[sound]!.$1;

String formatHz(double hz) =>
    '${hz == hz.roundToDouble() ? hz.round() : hz.toStringAsFixed(1)} Hz';

String trackName(PresetTrack track, {required bool korean}) {
  if (track.isTone) return formatHz(track.toneHz!);
  final sound = Sound.byId(track.soundId);
  return sound == null ? track.soundId! : soundName(sound, korean: korean);
}

String mixName(List<PresetTrack> tracks, {required bool korean}) =>
    tracks.map((t) => trackName(t, korean: korean)).join(' · ');

/// `7:59:05` or `29:12`.
String formatDuration(Duration d) {
  // Rounded up, so that a fresh 30 minute timer reads 30:00.
  final total = (d.inMilliseconds / 1000).ceil();
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

String formatClock(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
