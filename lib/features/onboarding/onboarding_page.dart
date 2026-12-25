import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audio/providers.dart';
import '../../core/strings.dart';
import '../home/home_page.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final points = [
      (
        Icons.grid_view_outlined,
        context.t(
          'Tap up to three sounds to mix them.',
          '소리를 눌러 최대 3개까지 섞습니다.',
        ),
      ),
      (
        Icons.bedtime_outlined,
        context.t(
          'Set a sleep timer. Sound keeps playing with the screen locked.',
          '수면 타이머를 맞추세요. 화면을 잠가도 소리는 계속됩니다.',
        ),
      ),
      (
        Icons.hearing_outlined,
        context.t(
          'Keep the volume low, especially for tones and headphones.',
          '음량은 낮게 두세요. 특히 톤과 이어폰은 주의하세요.',
        ),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 32),
                  Text(
                    context.t('Sounds for the night', '밤을 위한 소리'),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 24),
                  for (final (icon, text) in points)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(icon),
                      title: Text(text),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    ref.read(prefsProvider).setBool('onboarded', true);
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(builder: (_) => const HomePage()),
                    );
                  },
                  child: Text(context.t('Start', '시작')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
