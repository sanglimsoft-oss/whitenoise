import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../core/app_info.dart';
import '../../core/strings.dart';
import '../presets/presets_page.dart';
import '../settings/settings_page.dart';
import '../tone/tone_page.dart';
import 'dock.dart';

void openPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

void showMixFull(BuildContext context) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: Text(
        context.t('Up to 3 sounds. Remove one first.', '최대 3개입니다. 하나를 먼저 빼세요.'),
      ),
    ),
  );

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const _groups = {
    SoundGroup.basic: null,
    SoundGroup.rain: ('Rain', '비'),
    SoundGroup.water: ('Water and wind', '물·바람'),
    SoundGroup.night: ('Night and indoors', '밤·실내'),
    SoundGroup.travel: ('Travel', '이동'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerProvider);
    final player = ref.read(playerProvider.notifier);
    final grid = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 220,
      mainAxisExtent: 60 + MediaQuery.textScalerOf(context).scale(28),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
    );

    Widget tile(Sound sound) => SoundTile(
      key: ValueKey(sound.name),
      icon: soundIcon(sound),
      label: soundName(sound, korean: context.isKorean),
      selected: state.has(sound),
      onTap: () {
        if (!player.toggleSound(sound)) showMixFull(context);
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(AppInfo.nameEn, AppInfo.nameKo)),
        actions: [
          IconButton(
            tooltip: context.t('Saved mixes', '프리셋'),
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => openPage(context, const PresetsPage()),
          ),
          IconButton(
            tooltip: context.t('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => openPage(context, const SettingsPage()),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            for (final MapEntry(key: group, value: title)
                in _groups.entries) ...[
              if (title != null)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      context.t(title.$1, title.$2),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: grid,
                  delegate: SliverChildListDelegate([
                    for (final sound in Sound.values)
                      if (sound.group == group) tile(sound),
                    if (group == SoundGroup.basic)
                      SoundTile(
                        key: const ValueKey(toneKey),
                        icon: toneIcon,
                        label: context.t('Tone', '주파수'),
                        selected: state.hasTone,
                        onTap: () => openPage(context, const TonePage()),
                      ),
                  ]),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
      bottomNavigationBar: const Dock(),
    );
  }
}

class SoundTile extends StatelessWidget {
  const SoundTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.surface : colors.onSurface;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.onSurface : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: foreground, size: 22),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
