import 'package:whitenoise_core/whitenoise_core.dart';

enum TimerKind { minutes, endless, eightHours, until }

/// The sleep timer the user chose.
class TimerSetting {
  const TimerSetting.minutes(this.minutes)
    : kind = TimerKind.minutes,
      hour = 7,
      minute = 0;

  const TimerSetting.until(this.hour, this.minute)
    : kind = TimerKind.until,
      minutes = 30;

  const TimerSetting._(this.kind) : minutes = 30, hour = 7, minute = 0;

  static const endless = TimerSetting._(TimerKind.endless);
  static const eightHours = TimerSetting._(TimerKind.eightHours);

  final TimerKind kind;
  final int minutes;
  final int hour;
  final int minute;

  /// Starts a timer that ends according to this setting.
  SleepTimer start(DateTime at, {required int fadeMinutes}) {
    final fade = Duration(minutes: fadeMinutes);
    switch (kind) {
      case TimerKind.minutes:
        return SleepTimer.after(at, Duration(minutes: minutes), fade: fade);
      case TimerKind.endless:
        return SleepTimer.endless(at);
      case TimerKind.eightHours:
        final end = at.add(const Duration(hours: 8));
        return SleepTimer.until(
          at,
          hour: end.hour,
          minute: end.minute,
          fade: fade,
        );
      case TimerKind.until:
        return SleepTimer.until(at, hour: hour, minute: minute, fade: fade);
    }
  }

  String encode() => switch (kind) {
    TimerKind.minutes => 'm$minutes',
    TimerKind.endless => 'endless',
    TimerKind.eightHours => 'h8',
    TimerKind.until => 'u$hour:$minute',
  };

  /// Reads [encode]d text; anything else gives 30 minutes.
  static TimerSetting decode(String? text) {
    const fallback = TimerSetting.minutes(30);
    if (text == null) return fallback;
    if (text == 'endless') return endless;
    if (text == 'h8') return eightHours;
    if (text.startsWith('m')) {
      final n = int.tryParse(text.substring(1));
      return n != null && n >= 15 && n <= 120
          ? TimerSetting.minutes(n)
          : fallback;
    }
    final match = RegExp(r'^u(\d{1,2}):(\d{1,2})$').firstMatch(text);
    if (match == null) return fallback;
    final hour = int.parse(match[1]!);
    final minute = int.parse(match[2]!);
    return hour < 24 && minute < 60
        ? TimerSetting.until(hour, minute)
        : fallback;
  }

  @override
  bool operator ==(Object other) =>
      other is TimerSetting && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}
