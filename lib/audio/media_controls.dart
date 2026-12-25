import 'package:audio_service/audio_service.dart' as service;
import 'package:audio_service/audio_service.dart' hide PlaybackState;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../core/app_info.dart';
import '../core/strings.dart';
import 'player.dart';

/// Lock screen and notification controls. On Android its foreground service
/// is also what keeps the app alive through the night.
class MediaControls extends BaseAudioHandler {
  VoidCallback? onPlay;
  VoidCallback? onPause;
  VoidCallback? onStop;

  @override
  Future<void> play() async => onPlay?.call();

  @override
  Future<void> pause() async => onPause?.call();

  @override
  Future<void> stop() async => onStop?.call();

  void show(PlayerState state, {required bool korean}) {
    if (state.playback == PlaybackState.stopped) {
      playbackState.add(service.PlaybackState());
      return;
    }
    mediaItem.add(
      MediaItem(
        id: 'mix',
        title: mixName(state.tracks, korean: korean),
        artist: korean ? AppInfo.nameKo : AppInfo.nameEn,
      ),
    );
    final playing = state.isPlaying;
    playbackState.add(
      service.PlaybackState(
        controls: [
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.stop,
        ],
        androidCompactActionIndices: const [0, 1],
        processingState: AudioProcessingState.ready,
        playing: playing,
      ),
    );
  }
}

/// Connects the system controls to the player. The app still plays without
/// them if the service cannot start.
Future<void> attachMediaControls(ProviderContainer container) async {
  try {
    final controls = await AudioService.init(
      builder: MediaControls.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.whitenoise.playback',
        androidNotificationChannelName: 'Playback',
        // Lets playback resume after a call while the screen is off.
        androidStopForegroundOnPause: false,
      ),
    );
    final player = container.read(playerProvider.notifier);
    controls
      ..onPlay = player.play
      ..onPause = player.pause
      ..onStop = player.stop;
    container.listen(playerProvider, (previous, next) {
      if (previous?.playback == next.playback &&
          previous?.tracks == next.tracks) {
        return;
      }
      controls.show(
        next,
        korean: PlatformDispatcher.instance.locale.languageCode == 'ko',
      );
    });
  } on Exception catch (error) {
    debugPrint('media controls: $error');
  }
}
