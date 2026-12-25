import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitenoise/audio/audio_output.dart';
import 'package:whitenoise/audio/player.dart';
import 'package:whitenoise/audio/presets.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import 'fakes.dart';

void main() {
  Future<(Harness, ProviderContainer)> start() async {
    final harness = await Harness.create();
    final container = ProviderContainer(overrides: harness.overrides);
    addTearDown(container.dispose);
    container.listen(playerProvider, (_, _) {});
    return (harness, container);
  }

  test('a call pauses and resumes without moving the end', () async {
    final (harness, container) = await start();
    final player = container.read(playerProvider.notifier);
    await player.play();
    final end = container.read(playerProvider).sleep!.endsAt;

    harness.output.controller.add(AudioEvent.interrupted);
    expect(container.read(playerProvider).playback, PlaybackState.interrupted);
    harness.now = harness.now.add(const Duration(minutes: 5));
    harness.output.controller.add(AudioEvent.resumable);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(playerProvider).isPlaying, isTrue);
    expect(container.read(playerProvider).sleep!.endsAt, end);
  });

  test('unplugged headphones pause, and a paused mix stays paused', () async {
    final (harness, container) = await start();
    await container.read(playerProvider.notifier).play();
    harness.output.controller.add(AudioEvent.noisy);
    harness.output.controller.add(AudioEvent.resumable);
    expect(container.read(playerProvider).playback, PlaybackState.paused);
  });

  test('removing the last track stops', () async {
    final (_, container) = await start();
    final player = container.read(playerProvider.notifier);
    await player.play();
    player.toggleSound(Sound.heavyRain);
    expect(container.read(playerProvider).playback, PlaybackState.stopped);
    expect(container.read(playerProvider).sleep, isNull);
  });

  test('a refused audio focus does not start', () async {
    final (harness, container) = await start();
    harness.output.allow = false;
    await container.read(playerProvider.notifier).play();
    expect(container.read(playerProvider).isPlaying, isFalse);
  });

  test('changing the fade keeps the end; timer settings round-trip', () async {
    final (harness, container) = await start();
    final player = container.read(playerProvider.notifier);
    await player.play();
    final end = container.read(playerProvider).sleep!.endsAt;
    harness.now = harness.now.add(const Duration(minutes: 3));
    player.setFade(10);
    expect(container.read(playerProvider).sleep!.endsAt, end);
    player.stop();

    for (final setting in const [
      TimerSetting.minutes(45),
      TimerSetting.until(6, 5),
      TimerSetting.endless,
      TimerSetting.eightHours,
    ]) {
      expect(TimerSetting.decode(setting.encode()), setting);
    }
    expect(TimerSetting.decode('m9999'), const TimerSetting.minutes(30));
  });

  test('mix, tone, timer and presets come back after a restart', () async {
    final (harness, container) = await start();
    final player = container.read(playerProvider.notifier);
    player.setTone(hz: 440, beatHz: 6);
    player.addTone();
    player.setMaster(0.5);
    player.setTimer(const TimerSetting.until(6, 30));
    player.setFade(15);

    final restarted = ProviderContainer(overrides: harness.overrides);
    addTearDown(restarted.dispose);
    final state = restarted.read(playerProvider);
    expect(state.tracks.length, 2);
    expect(state.toneHz, 440);
    expect(state.beatHz, 6);
    expect(state.master, 0.5);
    expect(state.timer, const TimerSetting.until(6, 30));
    expect(state.fadeMinutes, 15);
    expect(state.playback, PlaybackState.stopped);
  });

  test('damaged saved data falls back to the first-run values', () async {
    final harness = await Harness.create(const {
      'mix': '{"tracks": 3',
      'timer': 'u99:99',
      'fade': 999,
      'toneHz': -1.0,
      'presets': <String>['[]', '{"version":1}'],
    });
    final container = ProviderContainer(overrides: harness.overrides);
    addTearDown(container.dispose);
    final state = container.read(playerProvider);
    expect(state.tracks.single.soundId, Sound.heavyRain.name);
    expect(state.timer, const TimerSetting.minutes(30));
    expect(state.fadeMinutes, 5);
    expect(state.toneHz, 200);
    expect(container.read(presetsProvider), everyElement(isNull));
  });
}
