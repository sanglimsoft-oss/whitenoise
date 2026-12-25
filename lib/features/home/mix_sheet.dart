import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audio/player.dart';
import '../../core/strings.dart';
import '../presets/presets_page.dart';
import 'home_page.dart';

/// Volume of each track and of the whole mix.
class MixSheet extends ConsumerWidget {
  const MixSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final player = ref.read(playerProvider.notifier);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (state.tracks.isEmpty)
          Text(context.t('No sounds in the mix.', '섞은 소리가 없습니다.')),
        for (final track in state.tracks)
          _Volume(
            label: trackName(track, korean: context.isKorean),
            value: track.volume,
            onChanged: (v) => player.setVolume(trackKey(track), v),
            onRemove: () => player.removeTrack(trackKey(track)),
          ),
        const Divider(),
        _Volume(
          label: context.t('Master volume', '전체 음량'),
          value: state.master,
          onChanged: player.setMaster,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            openPage(context, const PresetsPage());
          },
          icon: const Icon(Icons.bookmark_add_outlined),
          label: Text(context.t('Save or load mixes', '프리셋 저장·불러오기')),
        ),
      ],
    );
  }
}

class _Volume extends StatelessWidget {
  const _Volume({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onRemove,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: value,
                semanticFormatterCallback: (v) =>
                    '$label ${(v * 100).round()}%',
                onChanged: onChanged,
              ),
            ),
            if (onRemove != null)
              IconButton(
                tooltip: context.t('Remove $label', '$label 빼기'),
                onPressed: onRemove,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ],
    );
  }
}
