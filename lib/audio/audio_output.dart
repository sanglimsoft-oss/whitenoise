import 'dart:async';
import 'dart:typed_data';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

/// What the system does to our audio.
enum AudioEvent {
  /// A call or another app took over.
  interrupted,

  /// It ended and playback may continue.
  resumable,

  /// Play more quietly for a moment.
  duck,
  unduck,

  /// The headphones were unplugged.
  noisy,
}

/// Where rendered audio goes. Tests replace it with a fake.
abstract class AudioOutput {
  /// Called whenever the output is about to run out of audio.
  set onNeedData(VoidCallback callback);

  Stream<AudioEvent> get events;

  /// Takes the audio focus; false when the system refuses.
  Future<bool> activate();

  /// Queues interleaved stereo samples.
  Future<void> feed(Int16List samples);

  /// Gives the audio focus back once the queued audio has played.
  Future<void> deactivate();
}

/// Streams PCM to the device. Audio keeps coming with the screen off because
/// of the iOS audio background mode and the Android media service.
class PcmAudioOutput implements AudioOutput {
  PcmAudioOutput({this.sampleRate = 44100});

  final int sampleRate;
  final _events = StreamController<AudioEvent>.broadcast();
  VoidCallback _onNeedData = () {};
  Future<AudioSession>? _session;
  int _generation = 0;

  @override
  set onNeedData(VoidCallback callback) => _onNeedData = callback;

  @override
  Stream<AudioEvent> get events => _events.stream;

  @override
  Future<bool> activate() async {
    _generation++;
    try {
      // Shared, so that a second tap cannot set the device up twice.
      final session = await (_session ??= _open());
      return await session.setActive(true);
    } on Exception catch (error) {
      debugPrint('audio: $error');
      _session = null;
      return false;
    }
  }

  Future<AudioSession> _open() async {
    await FlutterPcmSound.setLogLevel(LogLevel.error);
    await FlutterPcmSound.setup(
      sampleRate: sampleRate,
      channelCount: 2,
      iosAudioCategory: IosAudioCategory.playback,
      iosAllowBackgroundAudio: true,
    );
    // Ask for more while about 0.3 s is still queued.
    await FlutterPcmSound.setFeedThreshold(sampleRate * 3 ~/ 10);
    FlutterPcmSound.setFeedCallback((_) => _onNeedData());

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    session.interruptionEventStream.listen((event) {
      if (event.type == AudioInterruptionType.duck) {
        _events.add(event.begin ? AudioEvent.duck : AudioEvent.unduck);
      } else if (event.begin) {
        _events.add(AudioEvent.interrupted);
      } else if (event.type == AudioInterruptionType.pause) {
        _events.add(AudioEvent.resumable);
      }
    });
    session.becomingNoisyEventStream.listen(
      (_) => _events.add(AudioEvent.noisy),
    );
    return session;
  }

  @override
  Future<void> feed(Int16List samples) async {
    try {
      await FlutterPcmSound.feed(
        PcmArrayInt16(bytes: ByteData.sublistView(samples)),
      );
    } on Exception catch (error) {
      debugPrint('audio: $error');
    }
  }

  @override
  Future<void> deactivate() async {
    final generation = ++_generation;
    await Future<void>.delayed(const Duration(seconds: 1));
    if (generation != _generation) return;
    try {
      await (await _session)?.setActive(false);
    } on Exception catch (error) {
      debugPrint('audio: $error');
    }
  }
}
