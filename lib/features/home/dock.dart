import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../audio/providers.dart';
import '../../core/strings.dart';
import '../timer/timer_page.dart';
import 'home_page.dart';
import 'mix_sheet.dart';

/// Rebuilds once a second while [active].
class Ticking extends StatefulWidget {
  const Ticking({super.key, required this.active, required this.builder});

  final bool active;
  final WidgetBuilder builder;

  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  Timer? _timer;

  void _update() {
    if (widget.active) {
      _timer ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(Ticking oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

/// One line about when the sound ends.
String timerSummary(BuildContext context, PlayerState state, DateTime now) {
  final left = state.sleep?.remaining(now);
  if (left != null) {
    return context.t(
      '${formatDuration(left)} left',
      '${formatDuration(left)} 남음',
    );
  }
  final timer = state.timer;
  return switch (timer.kind) {
    TimerKind.minutes => context.t(
      'Stops after ${timer.minutes} min',
      '${timer.minutes}분 뒤 끔',
    ),
    TimerKind.endless => context.t('Plays until stopped', '계속 재생'),
    TimerKind.eightHours => context.t('Stops after 8 hours', '8시간 뒤 끔'),
    TimerKind.until => context.t(
      'Stops at ${formatClock(timer.hour, timer.minute)}',
      '${formatClock(timer.hour, timer.minute)}에 끔',
    ),
  };
}

class PlayButton extends ConsumerWidget {
  const PlayButton({super.key, this.size = 52});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    return IconButton.filled(
      tooltip: state.isPlaying
          ? context.t('Pause', '일시정지')
          : context.t('Play', '재생'),
      iconSize: size / 2,
      constraints: BoxConstraints.tightFor(width: size, height: size),
      onPressed: state.tracks.isEmpty
          ? null
          : () => ref.read(playerProvider.notifier).toggle(),
      icon: Icon(state.isPlaying ? Icons.pause : Icons.play_arrow),
    );
  }
}

class Dock extends ConsumerWidget {
  const Dock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final now = ref.watch(clockProvider);
    final theme = Theme.of(context);
    final title = state.tracks.isEmpty
        ? context.t('Pick a sound', '소리를 고르세요')
        : mixName(state.tracks, korean: context.isKorean);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const PlayButton(),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  key: const ValueKey('open-timer'),
                  onTap: () => openPage(context, const TimerPage()),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      Ticking(
                        active: state.playback != PlaybackState.stopped,
                        builder: (context) => Text(
                          state.loading
                              ? context.t('Preparing sound…', '소리 준비 중…')
                              : timerSummary(context, state, now()),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: context.t('Timer', '타이머'),
                onPressed: () => openPage(context, const TimerPage()),
                icon: const Icon(Icons.bedtime_outlined),
              ),
              IconButton(
                tooltip: context.t('Adjust', '조절'),
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => const MixSheet(),
                ),
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
