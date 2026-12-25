import 'package:test/test.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

void main() {
  final start = DateTime.utc(2026, 1, 31, 23);
  DateTime plus(int minutes) => start.add(Duration(minutes: minutes));

  test('fades to zero at the end', () {
    final timer = SleepTimer.after(
      start,
      const Duration(minutes: 60),
      fade: const Duration(minutes: 10),
    );
    expect(timer.gainAt(plus(0)), 1);
    expect(timer.gainAt(plus(50)), 1);
    expect(timer.gainAt(plus(55)), 0.25);
    expect(timer.gainAt(plus(60)), 0);
    expect(timer.remaining(plus(45)), const Duration(minutes: 15));
    expect(timer.isFinished(plus(59)), isFalse);
    expect(timer.isFinished(plus(500)), isTrue);
  });

  test('without a fade it stops at full volume', () {
    final timer = SleepTimer.after(start, minTimer);
    expect(timer.gainAt(plus(14)), 1);
    expect(timer.gainAt(plus(15)), 0);
  });

  test('endless never finishes', () {
    final timer = SleepTimer.endless(start);
    expect(timer.remaining(plus(9999)), isNull);
    expect(timer.isFinished(plus(9999)), isFalse);
    expect(timer.gainAt(plus(9999)), 1);
  });

  test('wake time rolls over to the next day and month', () {
    final next = SleepTimer.until(start, hour: 7, minute: 30);
    expect(next.endsAt, DateTime.utc(2026, 2, 1, 7, 30));
    final today = SleepTimer.until(start, hour: 23, minute: 30);
    expect(today.endsAt, plus(30));
    final same = SleepTimer.until(start, hour: 23, minute: 0);
    expect(same.endsAt, DateTime.utc(2026, 2, 1, 23));
  });

  test('a fade longer than the session is shortened', () {
    final timer = SleepTimer.until(start, hour: 23, minute: 10, fade: maxFade);
    expect(timer.fade, const Duration(minutes: 10));
    expect(timer.gainAt(start), 1);
  });

  test('rejects out-of-range values', () {
    expect(
      () => SleepTimer.after(start, const Duration(minutes: 14)),
      throwsArgumentError,
    );
    expect(
      () => SleepTimer.after(start, const Duration(minutes: 121)),
      throwsArgumentError,
    );
    expect(
      () => SleepTimer.after(start, maxTimer, fade: const Duration(minutes: 1)),
      throwsArgumentError,
    );
    expect(
      () => SleepTimer.until(start, hour: 24, minute: 0),
      throwsRangeError,
    );
  });

  test('only interrupted playback resumes by itself', () {
    const began = PlaybackEvent.interruptionBegan;
    const ended = PlaybackEvent.interruptionEnded;
    final call = nextPlaybackState(PlaybackState.playing, began);
    expect(call, PlaybackState.interrupted);
    expect(nextPlaybackState(call, ended), PlaybackState.playing);
    final paused = nextPlaybackState(PlaybackState.paused, began);
    expect(nextPlaybackState(paused, ended), PlaybackState.paused);
    expect(
      nextPlaybackState(call, PlaybackEvent.timerFinished),
      PlaybackState.stopped,
    );
    expect(
      nextPlaybackState(PlaybackState.stopped, PlaybackEvent.pause),
      PlaybackState.stopped,
    );
  });
}
