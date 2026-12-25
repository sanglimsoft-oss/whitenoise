import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../audio/presets.dart';
import '../../core/strings.dart';

class PresetsPage extends ConsumerWidget {
  const PresetsPage({super.key});

  void _save(BuildContext context, WidgetRef ref, int slot) {
    final state = ref.read(playerProvider);
    if (state.tracks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('Pick a sound first.', '먼저 소리를 고르세요.')),
        ),
      );
      return;
    }
    final timer = state.timer;
    ref
        .read(presetsProvider.notifier)
        .set(
          slot,
          SavedMix(
            Preset(
              name: mixName(state.tracks, korean: context.isKorean),
              tracks: state.tracks,
              master: state.master,
              timerMinutes: timer.kind == TimerKind.minutes
                  ? timer.minutes
                  : null,
              fadeMinutes: state.fadeMinutes,
            ),
            timer,
          ),
        );
  }

  Future<void> _rename(
    BuildContext context,
    WidgetRef ref,
    int slot,
    SavedMix mix,
  ) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(mix.preset.name),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    ref
        .read(presetsProvider.notifier)
        .set(slot, SavedMix(mix.preset.copyWith(name: name), mix.timer));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slots = ref.watch(presetsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.t('Saved mixes', '프리셋'))),
      body: SafeArea(
        child: ListView(
          children: [
            for (final (i, mix) in slots.indexed)
              if (mix == null)
                ListTile(
                  key: ValueKey('slot-$i'),
                  leading: const Icon(Icons.add),
                  title: Text(context.t('Empty slot ${i + 1}', '빈 칸 ${i + 1}')),
                  subtitle: Text(
                    context.t('Tap to save the current mix', '눌러서 지금 믹스 저장'),
                  ),
                  onTap: () => _save(context, ref, i),
                )
              else
                ListTile(
                  key: ValueKey('slot-$i'),
                  leading: const Icon(Icons.play_circle_outline),
                  title: Text(mix.preset.name),
                  subtitle: Text(
                    mixName(mix.preset.tracks, korean: context.isKorean),
                  ),
                  onTap: () {
                    final player = ref.read(playerProvider.notifier);
                    player.apply(mix.preset, mix.timer);
                    player.play();
                    Navigator.of(context).pop();
                  },
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      switch (action) {
                        case 'save':
                          _save(context, ref, i);
                        case 'rename':
                          _rename(context, ref, i, mix);
                        case 'delete':
                          ref.read(presetsProvider.notifier).set(i, null);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'save',
                        child: Text(
                          context.t('Replace with current', '지금 믹스로 바꾸기'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(context.t('Rename', '이름 바꾸기')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.t('Delete', '삭제')),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.initial);

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(context.t('Rename', '이름 바꾸기')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('Cancel', '취소')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(context.t('OK', '확인')),
        ),
      ],
    );
  }
}
