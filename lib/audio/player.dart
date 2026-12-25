import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import 'audio_output.dart';
import 'providers.dart';
import 'timer_setting.dart';

export 'timer_setting.dart';

/// Frames rendered per block, 0.2 s.
const int chunkFrames = 8820;

/// Loops kept in memory, so that going back to a mix needs no new synthesis.
const int cachedLoops = maxTracks + 1;

class PlayerState {
  const PlayerState({
    required this.tracks,
    this.master = 0.8,
    this.timer = const TimerSetting.minutes(30),
    this.fadeMinutes = 5,
    this.playback = PlaybackState.stopped,
    this.sleep,
    this.toneHz = 200,
    this.beatHz = 0,
    this.toneVolume = 0.6,
    this.loading = false,
  });

  final List<PresetTrack> tracks;
  final double master;
  final TimerSetting timer;
  final int fadeMinutes;
  final PlaybackState playback;

  /// The running timer; null while stopped.
  final SleepTimer? sleep;

  /// Last tone settings, kept while the tone is not part of the mix.
  final double toneHz;
  final double beatHz;
  final double toneVolume;

  /// Whether a sound is still being synthesized.
  final bool loading;

  bool get isPlaying => playback == PlaybackState.playing;
  bool get hasTone => tracks.any((t) => t.isTone);
  bool get isFull => tracks.length >= maxTracks;
  bool has(Sound sound) => tracks.any((t) => t.soundId == sound.name);

  PlayerState copyWith({
    List<PresetTrack>? tracks,
    double? master,
    TimerSetting? timer,
    int? fadeMinutes,
    PlaybackState? playback,
    SleepTimer? Function()? sleep,
    double? toneHz,
    double? beatHz,
    double? toneVolume,
    bool? loading,
  }) => PlayerState(
    tracks: tracks ?? this.tracks,
    master: master ?? this.master,
    timer: timer ?? this.timer,
    fadeMinutes: fadeMinutes ?? this.fadeMinutes,
    playback: playback ?? this.playback,
    sleep: sleep == null ? this.sleep : sleep(),
    toneHz: toneHz ?? this.toneHz,
    beatHz: beatHz ?? this.beatHz,
    toneVolume: toneVolume ?? this.toneVolume,
    loading: loading ?? this.loading,
  );
}

/// Key of a track inside the engine.
String trackKey(PresetTrack track) => track.soundId ?? toneKey;

final playerProvider = NotifierProvider<PlayerController, PlayerState>(
  PlayerController.new,
);

class PlayerController extends Notifier<PlayerState> {
  final MixEngine _engine = MixEngine();
  final Map<Sound, Float32List> _loops = {};
  final Set<Sound> _pending = {};
  Timer? _watchdog;
  DateTime? _lastFeed;
  double _duck = 1;

  AudioOutput get _output => ref.read(audioOutputProvider);
  DateTime get _now => ref.read(clockProvider)();

  @override
  PlayerState build() {
    final output = ref.watch(audioOutputProvider);
    output.onNeedData = _pump;
    final events = output.events.listen(_onAudioEvent);
    ref.onDispose(() {
      events.cancel();
      _watchdog?.cancel();
    });
    return _restore();
  }

  PlayerState _restore() {
    final prefs = ref.read(prefsProvider);
    var tracks = [PresetTrack.sound(Sound.heavyRain.name, volume: 0.8)];
    var master = 0.8;
    final saved = prefs.getString('mix');
    if (saved != null) {
      try {
        final json = jsonDecode(saved) as Map<String, Object?>;
        if ((json['tracks'] as List).isEmpty) {
          tracks = [];
          master = (json['master'] as num).toDouble().clamp(0.0, 1.0);
        } else {
          final preset = Preset.fromJson(json);
          tracks = [
            for (final t in preset.tracks)
              if (t.isTone || Sound.byId(t.soundId) != null) t,
          ];
          master = preset.master;
        }
      } on Object {
        // A damaged value falls back to the first-run mix.
      }
    }
    final fade = prefs.getInt('fade') ?? 5;
    final hz = prefs.getDouble('toneHz') ?? 200;
    final beat = prefs.getDouble('beatHz') ?? 0;
    return PlayerState(
      tracks: tracks,
      master: master,
      timer: TimerSetting.decode(prefs.getString('timer')),
      fadeMinutes: fade == 0 || (fade >= 5 && fade <= 30) ? fade : 5,
      toneHz: hz >= minToneHz && hz <= maxToneHz ? hz : 200,
      beatHz: beat == 0 || (beat >= minBeatHz && beat <= maxBeatHz) ? beat : 0,
      toneVolume: (prefs.getDouble('toneVolume') ?? 0.6).clamp(0.0, 1.0),
    );
  }

  void _save() {
    final prefs = ref.read(prefsProvider);
    prefs.setString(
      'mix',
      jsonEncode(
        state.tracks.isEmpty
            ? {'tracks': <Object>[], 'master': state.master}
            : Preset(
                name: 'current',
                tracks: state.tracks,
                master: state.master,
              ).toJson(),
      ),
    );
    prefs.setString('timer', state.timer.encode());
    prefs.setInt('fade', state.fadeMinutes);
    prefs.setDouble('toneHz', state.toneHz);
    prefs.setDouble('beatHz', state.beatHz);
    prefs.setDouble('toneVolume', state.toneVolume);
  }

  // Mix

  /// Adds or removes [sound]; false when the mix is already full.
  bool toggleSound(Sound sound) {
    if (state.has(sound)) {
      removeTrack(sound.name);
      return true;
    }
    if (state.isFull) return false;
    _setTracks([...state.tracks, PresetTrack.sound(sound.name, volume: 0.8)]);
    return true;
  }

  /// Puts the tone into the mix; false when the mix is already full.
  bool addTone() {
    if (state.hasTone) return true;
    if (state.isFull) return false;
    _setTracks([...state.tracks, _tone()]);
    return true;
  }

  PresetTrack _tone() => PresetTrack.tone(
    state.toneHz,
    beatHz: state.beatHz,
    volume: state.toneVolume,
  );

  void setTone({double? hz, double? beatHz, double? volume}) {
    state = state.copyWith(
      toneHz: hz?.clamp(minToneHz, maxToneHz),
      beatHz: beatHz,
      toneVolume: volume,
    );
    _setTracks([for (final t in state.tracks) t.isTone ? _tone() : t]);
  }

  void removeTrack(String key) {
    _setTracks([
      for (final t in state.tracks)
        if (trackKey(t) != key) t,
    ]);
    if (state.tracks.isEmpty) stop();
  }

  void setVolume(String key, double volume) {
    if (key == toneKey) {
      setTone(volume: volume);
      return;
    }
    _setTracks([
      for (final t in state.tracks)
        trackKey(t) == key ? PresetTrack.sound(key, volume: volume) : t,
    ]);
  }

  void setMaster(double value) {
    state = state.copyWith(master: value);
    _engine.master = value;
    _save();
  }

  /// Replaces the mix with a saved one.
  void apply(Preset preset, TimerSetting timer) {
    final tracks = [
      for (final t in preset.tracks)
        if (t.isTone || Sound.byId(t.soundId) != null) t,
    ];
    // A damaged or newer preset may name only sounds that do not exist.
    if (tracks.isEmpty) return;
    final tone = tracks.where((t) => t.isTone).firstOrNull;
    state = state.copyWith(
      master: preset.master,
      fadeMinutes: preset.fadeMinutes,
      toneHz: tone?.toneHz,
      beatHz: tone?.beatHz,
      toneVolume: tone?.volume,
    );
    _setTracks(tracks);
    setTimer(timer);
  }

  void _setTracks(List<PresetTrack> tracks) {
    state = state.copyWith(tracks: tracks);
    _save();
    if (state.playback != PlaybackState.stopped) _sync();
  }

  /// Brings the engine in line with the chosen tracks.
  void _sync() {
    _engine.master = state.master;
    final wanted = {for (final t in state.tracks) trackKey(t)};
    for (final key in _engine.keys.difference(wanted)) {
      _engine.remove(key);
    }
    for (final track in state.tracks) {
      if (track.isTone) {
        _engine.setTone(
          track.toneHz!,
          beatHz: track.beatHz,
          volume: track.volume,
        );
        continue;
      }
      final sound = Sound.byId(track.soundId)!;
      // Put back at the end: the first key is the longest unused one.
      final loop = _loops.remove(sound);
      if (loop != null) _loops[sound] = loop;
      if (loop == null) {
        _load(sound);
      } else {
        _engine.setLoop(
          sound.name,
          loop,
          volume: track.volume,
          stereo: sound.stereo,
        );
      }
    }
    _trimLoops(wanted);
  }

  /// Loops are a few megabytes each; drops the longest unused ones.
  void _trimLoops(Set<String> wanted) {
    final unused = [
      for (final sound in _loops.keys)
        if (!wanted.contains(sound.name)) sound,
    ];
    for (final sound in unused) {
      if (_loops.length <= cachedLoops) break;
      _loops.remove(sound);
    }
  }

  Future<void> _load(Sound sound) async {
    if (!_pending.add(sound)) return;
    state = state.copyWith(loading: true);
    Float32List? loop;
    try {
      loop = await ref.read(loopLoaderProvider)(sound);
    } on Object catch (error) {
      debugPrint('synthesis: $error');
    }
    _pending.remove(sound);
    if (!ref.mounted) return;
    state = state.copyWith(loading: _pending.isNotEmpty);
    if (loop != null && state.has(sound)) {
      _loops[sound] = loop;
      _sync();
    }
  }

  // Transport

  Future<void> toggle() => state.isPlaying ? Future.sync(pause) : play();

  Future<void> play() async {
    if (state.isPlaying || state.tracks.isEmpty) return;
    if (!await _output.activate()) return;
    if (!ref.mounted || state.isPlaying || state.tracks.isEmpty) return;
    final now = _now;
    var sleep = state.sleep;
    if (sleep == null || sleep.isFinished(now)) {
      sleep = state.timer.start(now, fadeMinutes: state.fadeMinutes);
    }
    state = state.copyWith(
      playback: nextPlaybackState(state.playback, PlaybackEvent.play),
      sleep: () => sleep,
    );
    _duck = 1;
    _engine.mute();
    _sync();
    _pump();
    _watchdog?.cancel();
    // Restarts the stream if a request for data ever gets lost. It also runs
    // while paused or interrupted, so that the timer still ends the session and
    // Android lets go of the foreground service and its wake lock.
    _watchdog = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.sleep?.isFinished(_now) ?? false) {
        stop();
        return;
      }
      final last = _lastFeed;
      if (last == null || _now.difference(last).inMilliseconds >= 900) _pump();
    });
  }

  void pause() {
    final wasPlaying = state.isPlaying;
    state = state.copyWith(
      playback: nextPlaybackState(state.playback, PlaybackEvent.pause),
    );
    if (wasPlaying) _fadeOut();
  }

  void stop() {
    if (state.playback == PlaybackState.stopped) return;
    _watchdog?.cancel();
    final wasPlaying = state.isPlaying;
    state = state.copyWith(
      playback: nextPlaybackState(state.playback, PlaybackEvent.stop),
      sleep: () => null,
    );
    if (wasPlaying) _fadeOut();
    _output.deactivate();
  }

  void _fadeOut() {
    _output.feed(_engine.render(chunkFrames, level: 0));
  }

  void _pump() {
    if (!state.isPlaying) return;
    final now = _now;
    final sleep = state.sleep!;
    if (sleep.isFinished(now)) {
      stop();
      return;
    }
    _lastFeed = now;
    _output.feed(_engine.render(chunkFrames, level: sleep.gainAt(now) * _duck));
  }

  void _onAudioEvent(AudioEvent event) {
    switch (event) {
      case AudioEvent.duck:
        _duck = 0.25;
      case AudioEvent.unduck:
        _duck = 1;
      case AudioEvent.noisy:
        pause();
      case AudioEvent.interrupted:
        state = state.copyWith(
          playback: nextPlaybackState(
            state.playback,
            PlaybackEvent.interruptionBegan,
          ),
        );
      case AudioEvent.resumable:
        if (state.playback != PlaybackState.interrupted) return;
        if (state.sleep?.isFinished(_now) ?? false) {
          stop();
        } else {
          play();
        }
    }
  }

  // Timer

  void setTimer(TimerSetting timer) {
    state = state.copyWith(timer: timer);
    if (state.sleep != null) _restartTimer(_now);
    _save();
  }

  /// Changes the fade without moving the end of a running timer.
  void setFade(int minutes) {
    state = state.copyWith(fadeMinutes: minutes);
    final sleep = state.sleep;
    if (sleep != null) _restartTimer(sleep.startedAt);
    _save();
  }

  void _restartTimer(DateTime from) {
    final sleep = state.timer.start(from, fadeMinutes: state.fadeMinutes);
    state = state.copyWith(sleep: () => sleep);
  }
}
