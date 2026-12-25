import 'dart:math' as math;

/// Shortest fixed timer.
const Duration minTimer = Duration(minutes: 15);

/// Longest fixed timer. Use [SleepTimer.until] or no end for longer nights.
const Duration maxTimer = Duration(minutes: 120);

/// Shortest fade-out.
const Duration minFade = Duration(minutes: 5);

/// Longest fade-out.
const Duration maxFade = Duration(minutes: 30);

/// Decides when playback ends and how loud it is until then.
///
/// Everything is derived from timestamps, never from counted ticks, so the
/// answer is right even after the app was suspended. Pauses do not move the
/// end: a call at night should not make the sound last longer.
class SleepTimer {
  const SleepTimer._(this.startedAt, this.endsAt, this.fade);

  /// Plays until the user stops it.
  const SleepTimer.endless(DateTime startedAt)
      : this._(startedAt, null, Duration.zero);

  /// Ends [length] after [startedAt], fading over the last [fade].
  factory SleepTimer.after(
    DateTime startedAt,
    Duration length, {
    Duration fade = Duration.zero,
  }) {
    if (length < minTimer || length > maxTimer) {
      throw ArgumentError.value(length, 'length');
    }
    return SleepTimer._(startedAt, startedAt.add(length), _check(fade, length));
  }

  /// Ends exactly [length] after [startedAt], for nights longer than
  /// [maxTimer]. Elapsed time, so a clock change does not move the end.
  factory SleepTimer.overnight(
    DateTime startedAt,
    Duration length, {
    Duration fade = Duration.zero,
  }) {
    if (length <= maxTimer) throw ArgumentError.value(length, 'length');
    return SleepTimer._(startedAt, startedAt.add(length), _check(fade, length));
  }

  /// Ends the next time the local clock shows [hour]:[minute].
  factory SleepTimer.until(
    DateTime startedAt, {
    required int hour,
    required int minute,
    Duration fade = Duration.zero,
  }) {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');
    DateTime at(int day) => startedAt.isUtc
        ? DateTime.utc(startedAt.year, startedAt.month, day, hour, minute)
        : DateTime(startedAt.year, startedAt.month, day, hour, minute);
    var end = at(startedAt.day);
    if (!end.isAfter(startedAt)) end = at(startedAt.day + 1);
    final length = end.difference(startedAt);
    return SleepTimer._(startedAt, end, _check(fade, length));
  }

  /// When playback began.
  final DateTime startedAt;

  /// When playback ends, or null for an endless session.
  final DateTime? endsAt;

  /// Length of the fade-out before [endsAt]; zero for a hard stop.
  final Duration fade;

  /// Time left at [now], or null for an endless session.
  Duration? remaining(DateTime now) {
    final end = endsAt;
    if (end == null) return null;
    final left = end.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Whether playback should have stopped by [now].
  bool isFinished(DateTime now) => remaining(now) == Duration.zero;

  /// Gain multiplier at [now]: 1 before the fade, 0 at the end.
  double gainAt(DateTime now) {
    final left = remaining(now);
    if (left == null) return 1;
    if (left == Duration.zero) return 0;
    if (fade == Duration.zero || left >= fade) return 1;
    // Squared so that the change is heard as gradual rather than sudden.
    return math.pow(left.inMicroseconds / fade.inMicroseconds, 2).toDouble();
  }

  // A fade longer than the session is shortened to fit it.
  static Duration _check(Duration fade, Duration length) {
    if (fade == Duration.zero) return fade;
    if (fade < minFade || fade > maxFade) {
      throw ArgumentError.value(fade, 'fade');
    }
    return fade > length ? length : fade;
  }
}

/// What the player is doing.
enum PlaybackState {
  /// Nothing is playing.
  stopped,

  /// Sound is audible.
  playing,

  /// The user paused.
  paused,

  /// A call or another app took the audio; playback resumes by itself.
  interrupted,
}

/// Something that happens to the player.
enum PlaybackEvent {
  /// The user pressed play.
  play,

  /// The user pressed pause.
  pause,

  /// The user pressed stop.
  stop,

  /// Another app took the audio.
  interruptionBegan,

  /// The interruption ended and resuming is allowed.
  interruptionEnded,

  /// The sleep timer ran out.
  timerFinished,
}

/// Returns the state after [event].
///
/// Only sound that was playing when interrupted comes back on its own.
PlaybackState nextPlaybackState(PlaybackState state, PlaybackEvent event) =>
    switch (event) {
      PlaybackEvent.play => PlaybackState.playing,
      PlaybackEvent.stop ||
      PlaybackEvent.timerFinished =>
        PlaybackState.stopped,
      PlaybackEvent.pause =>
        state == PlaybackState.stopped ? state : PlaybackState.paused,
      PlaybackEvent.interruptionBegan =>
        state == PlaybackState.playing ? PlaybackState.interrupted : state,
      PlaybackEvent.interruptionEnded =>
        state == PlaybackState.interrupted ? PlaybackState.playing : state,
    };
