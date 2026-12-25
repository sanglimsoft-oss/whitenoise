import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../audio/providers.dart';
import '../../core/strings.dart';
import '../home/dock.dart';
import '../home/home_page.dart';
import 'night_clock_page.dart';

/// The night screen: time left in a large ring on black.
class TimerPage extends ConsumerStatefulWidget {
  const TimerPage({super.key});

  @override
  ConsumerState<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends ConsumerState<TimerPage> {
  double? _dragging;

  Future<void> _pickWakeTime(TimerSetting current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null || !mounted) return;
    ref
        .read(playerProvider.notifier)
        .setTimer(TimerSetting.until(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider);
    final player = ref.read(playerProvider.notifier);
    final timer = state.timer;
    final theme = sanglimTheme(Brightness.dark);
    final slider =
        _dragging ??
        (timer.kind == TimerKind.minutes ? timer.minutes.toDouble() : 30.0);

    return Theme(
      data: theme.copyWith(scaffoldBackgroundColor: Colors.black),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(context.t('Sleep timer', '수면 타이머')),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Center(
                child: Ticking(
                  active: state.playback != PlaybackState.stopped,
                  builder: (context) => _Ring(
                    state: state,
                    now: ref.read(clockProvider)(),
                    preview: _dragging?.round(),
                  ),
                ),
              ),
              Slider(
                key: const ValueKey('timer-slider'),
                value: slider,
                min: 15,
                max: 120,
                divisions: 7,
                label: context.t('${slider.round()} min', '${slider.round()}분'),
                onChanged: (v) => setState(() => _dragging = v),
                onChangeEnd: (v) {
                  player.setTimer(TimerSetting.minutes(v.round()));
                  setState(() => _dragging = null);
                },
              ),
              _Chips([
                ChoiceChip(
                  label: Text(context.t('No limit', '계속')),
                  selected: timer.kind == TimerKind.endless,
                  onSelected: (_) => player.setTimer(TimerSetting.endless),
                ),
                ChoiceChip(
                  label: Text(context.t('8 hours', '8시간')),
                  selected: timer.kind == TimerKind.eightHours,
                  onSelected: (_) => player.setTimer(TimerSetting.eightHours),
                ),
                ChoiceChip(
                  label: Text(
                    timer.kind == TimerKind.until
                        ? context.t(
                            'Until ${formatClock(timer.hour, timer.minute)}',
                            '${formatClock(timer.hour, timer.minute)}까지',
                          )
                        : context.t('Wake time', '기상 시각'),
                  ),
                  selected: timer.kind == TimerKind.until,
                  onSelected: (_) => _pickWakeTime(timer),
                ),
              ]),
              const SizedBox(height: 16),
              Text(
                context.t('Fade out', '서서히 줄이기'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              _Chips([
                for (final minutes in [0, 5, 10, 15, 30])
                  ChoiceChip(
                    label: Text(
                      minutes == 0
                          ? context.t('Off', '끔')
                          : context.t('$minutes min', '$minutes분'),
                    ),
                    selected: state.fadeMinutes == minutes,
                    onSelected: (_) => player.setFade(minutes),
                  ),
              ]),
              const Divider(height: 32),
              _Chips([
                for (final track in state.tracks)
                  InputChip(
                    label: Text(trackName(track, korean: context.isKorean)),
                    onDeleted: () => player.removeTrack(trackKey(track)),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add),
                  label: Text(context.t('Sounds', '소리')),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ]),
              const SizedBox(height: 20),
              const Center(child: PlayButton(size: 66)),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => openPage(context, const NightClockPage()),
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(context.t('Night clock', '검은 화면 시계')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chips extends StatelessWidget {
  const _Chips(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: children,
  );
}

class _Ring extends StatelessWidget {
  const _Ring({required this.state, required this.now, this.preview});

  final PlayerState state;
  final DateTime now;

  /// Minutes under the finger while the slider moves.
  final int? preview;

  @override
  Widget build(BuildContext context) {
    final timer = state.timer;
    final sleep = preview == null ? state.sleep : null;
    var progress = 0.0;
    var fadeShare = 0.0;
    String time;
    var caption = context.t('No fade', '바로 끔');

    final left = sleep?.remaining(now);
    final end = sleep?.endsAt;
    if (preview != null) {
      time = '$preview:00';
      progress = preview! / 120;
    } else if (left != null && end != null) {
      final total = end.difference(sleep!.startedAt);
      time = formatDuration(left);
      progress = left.inMilliseconds / total.inMilliseconds;
      fadeShare = sleep.fade.inMilliseconds / total.inMilliseconds;
    } else {
      switch (timer.kind) {
        case TimerKind.minutes:
          time = '${timer.minutes}:00';
          progress = timer.minutes / 120;
          fadeShare = state.fadeMinutes / 120;
        case TimerKind.endless:
          time = '∞';
          progress = 1;
        case TimerKind.eightHours:
          time = '8:00:00';
          progress = 1;
        case TimerKind.until:
          time = formatClock(timer.hour, timer.minute);
          progress = 1;
      }
    }

    if (timer.kind == TimerKind.endless && preview == null) {
      caption = context.t('Plays until stopped', '끌 때까지 재생');
    } else if (sleep != null && left! < sleep.fade) {
      final percent = (sleep.gainAt(now) * 100).round();
      caption = context.t('Fading · $percent%', '줄이는 중 · $percent%');
    } else if (state.fadeMinutes > 0) {
      caption = context.t(
        'Fades over the last ${state.fadeMinutes} min',
        '마지막 ${state.fadeMinutes}분 서서히',
      );
    }

    final size = math.min(MediaQuery.sizeOf(context).width - 64, 260.0);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(progress, math.min(fadeShare, progress)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                child: Text(
                  time,
                  key: const ValueKey('timer-time'),
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w200,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                caption,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(color: Color(0xFF8D9096), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress, this.fadeShare);

  final double progress;

  /// Part of the arc, at its end, during which the sound fades.
  final double fadeShare;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(6);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = const Color(0xFF222222);
    canvas.drawOval(rect, paint);
    const top = -math.pi / 2;
    paint
      ..color = SlTone.dark.accent
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, top, 2 * math.pi * progress, false, paint);
    if (fadeShare > 0) {
      // The arc shrinks toward the top, so its first part is played last.
      paint.color = const Color(0xFF6B5F47);
      canvas.drawArc(rect, top, 2 * math.pi * fadeShare, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.fadeShare != fadeShare;
}
