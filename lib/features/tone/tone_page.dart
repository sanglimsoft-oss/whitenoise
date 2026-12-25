import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../core/strings.dart';
import '../home/dock.dart';
import '../home/home_page.dart';

/// Slider position 0..1 to hertz on a logarithmic scale.
double positionToHz(double position) =>
    (minToneHz * math.pow(maxToneHz / minToneHz, position))
        .roundToDouble()
        .clamp(minToneHz, maxToneHz);

double hzToPosition(double hz) =>
    (math.log(hz / minToneHz) / math.log(maxToneHz / minToneHz)).clamp(
      0.0,
      1.0,
    );

class TonePage extends ConsumerWidget {
  const TonePage({super.key});

  Future<void> _type(BuildContext context, WidgetRef ref) async {
    final hz = await showDialog<double>(
      context: context,
      builder: (_) => const _HzDialog(),
    );
    if (hz != null && context.mounted) {
      ref.read(playerProvider.notifier).setTone(hz: hz);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final player = ref.read(playerProvider.notifier);
    final theme = Theme.of(context);
    final two = state.beatHz > 0;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Tone', '주파수'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: context.t('1 Hz lower', '1Hz 낮게'),
                  onPressed: () => player.setTone(hz: state.toneHz - 1),
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: TextButton(
                    key: const ValueKey('tone-hz'),
                    onPressed: () => _type(context, ref),
                    child: FittedBox(
                      child: Text(
                        formatHz(state.toneHz),
                        style: theme.textTheme.displayMedium?.copyWith(
                          fontWeight: FontWeight.w200,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: context.t('1 Hz higher', '1Hz 높게'),
                  onPressed: () => player.setTone(hz: state.toneHz + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Slider(
              value: hzToPosition(state.toneHz),
              semanticFormatterCallback: (v) => formatHz(positionToHz(v)),
              onChanged: (v) => player.setTone(hz: positionToHz(v)),
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text('20'), Text('200'), Text('2k'), Text('20k')],
            ),
            const SizedBox(height: 20),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(context.t('One tone', '한 음')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(context.t('Two tones', '두 음(좌우 차이)')),
                ),
              ],
              selected: {two},
              onSelectionChanged: (s) =>
                  player.setTone(beatHz: s.first ? 4 : 0),
            ),
            if (two) ...[
              const SizedBox(height: 16),
              Text(
                context.t(
                  'Difference ${formatHz(state.beatHz)}',
                  '좌우 차이 ${formatHz(state.beatHz)}',
                ),
              ),
              Slider(
                key: const ValueKey('beat-slider'),
                value: state.beatHz,
                min: minBeatHz,
                max: maxBeatHz,
                divisions: (maxBeatHz - minBeatHz).round(),
                onChanged: (v) => player.setTone(beatHz: v.roundToDouble()),
              ),
              Text(
                context.t(
                  'Left ${formatHz(state.toneHz)} · '
                      'Right ${formatHz(state.toneHz + state.beatHz)}',
                  '왼쪽 ${formatHz(state.toneHz)} · '
                      '오른쪽 ${formatHz(state.toneHz + state.beatHz)}',
                ),
              ),
              Text(
                context.t(
                  'Use headphones, so each ear hears its own tone.',
                  '좌우가 따로 들리려면 이어폰이 필요합니다.',
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 20),
            Text(context.t('Tone volume', '톤 음량')),
            Slider(
              key: const ValueKey('tone-volume'),
              value: state.toneVolume,
              onChanged: (v) => player.setTone(volume: v),
            ),
            Text(
              context.t(
                'High or loud tones can harm your hearing. Start quietly.',
                '높거나 큰 소리는 청력에 해로울 수 있습니다. 작게 시작하세요.',
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const PlayButton(),
                const SizedBox(width: 12),
                Expanded(
                  child: state.hasTone
                      ? OutlinedButton(
                          onPressed: () => player.removeTrack(toneKey),
                          child: Text(context.t('Remove from mix', '믹스에서 빼기')),
                        )
                      : FilledButton(
                          onPressed: () {
                            if (!player.addTone()) showMixFull(context);
                          },
                          child: Text(context.t('Add to mix', '믹스에 넣기')),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HzDialog extends StatefulWidget {
  const _HzDialog();

  @override
  State<_HzDialog> createState() => _HzDialogState();
}

class _HzDialogState extends State<_HzDialog> {
  final _controller = TextEditingController();
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final hz = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    if (hz == null || !(hz >= minToneHz && hz <= maxToneHz)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(hz);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(context.t('Frequency', '주파수 입력')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          suffixText: 'Hz',
          helperText: '20 – 20000',
          errorText: _invalid
              ? context.t('Enter 20 to 20000', '20~20000')
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('Cancel', '취소')),
        ),
        TextButton(onPressed: _submit, child: Text(context.t('OK', '확인'))),
      ],
    );
  }
}
