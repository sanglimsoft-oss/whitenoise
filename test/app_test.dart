import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

// Playback keeps a periodic timer and the dock a ticking label, so pumps are
// explicit while sound plays.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Finder tile(String id) => find.byKey(ValueKey(id));

void main() {
  testWidgets('onboarding leads to the home tiles once', (tester) async {
    final harness = await pumpApp(tester, values: const {});
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(tile('heavyRain'), findsOneWidget);
    expect(harness.prefs.getBool('onboarded'), isTrue);
  });

  testWidgets('mix three sounds, play and pause', (tester) async {
    final harness = await pumpApp(tester, size: const Size(400, 900));
    await tester.tap(tile('white'));
    await tester.tap(tile('pink'));
    await settle(tester);
    await tester.tap(tile('brown'));
    await settle(tester);
    expect(find.textContaining('Up to 3 sounds'), findsOneWidget);

    await tester.tap(find.byTooltip('Play'));
    await settle(tester);
    expect(find.textContaining('left'), findsOneWidget);
    harness.output.need();
    expect(harness.output.blocks.last.any((v) => v != 0), isTrue);

    await tester.tap(find.byTooltip('Pause'));
    await settle(tester);
    expect(harness.output.blocks.last.last, 0);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('tone joins the mix from its screen', (tester) async {
    final harness = await pumpApp(tester);
    await tester.scrollUntilVisible(tile('tone'), 100);
    await tester.tap(tile('tone'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two tones'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Left 200 Hz · Right 204 Hz'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tone-hz')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '30000');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Enter 20 to 20000'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '440');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('440 Hz'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Add to mix'), 100);
    await tester.tap(find.text('Add to mix'));
    await tester.pumpAndSettle();
    expect(find.text('Remove from mix'), findsOneWidget);
    expect(harness.prefs.getString('mix'), contains('"toneHz":440'));
  });

  testWidgets('timer screen sets the length and runs down', (tester) async {
    final harness = await pumpApp(tester);
    await tester.tap(find.byTooltip('Timer'));
    await tester.pumpAndSettle();
    expect(find.text('30:00'), findsOneWidget);
    await tester.tap(find.text('No limit'));
    await tester.pumpAndSettle();
    expect(find.text('∞'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('timer-slider')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('120:00'), findsOneWidget);

    await tester.scrollUntilVisible(find.byTooltip('Play'), 100);
    await tester.ensureVisible(find.byTooltip('Play'));
    await tester.pump();
    await tester.tap(find.byTooltip('Play'));
    await settle(tester);
    harness.now = harness.now.add(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('timer-time')),
      -100,
    );
    expect(find.text('1:00:00'), findsOneWidget);

    harness.now = harness.now.add(const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.scrollUntilVisible(find.byTooltip('Play'), 100);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('the timer also ends a paused session', (tester) async {
    final harness = await pumpApp(tester);
    await tester.tap(find.byTooltip('Play'));
    await settle(tester);
    await tester.tap(find.byTooltip('Pause'));
    await settle(tester);
    harness.now = harness.now.add(const Duration(minutes: 31));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Stops after 30 min'), findsOneWidget);
  });

  testWidgets('night clock keeps the screen on until tapped', (tester) async {
    final harness = await pumpApp(tester);
    await tester.tap(find.byTooltip('Timer'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Night clock'), 100);
    await tester.tap(find.text('Night clock'));
    await settle(tester);
    expect(find.text('23:00'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(harness.awake, [true, false]);
  });

  testWidgets('a mix is saved and loaded again', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Saved mixes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('slot-0')));
    await tester.pumpAndSettle();
    expect(find.text('Heavy rain'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('slot-0')));
    await settle(tester);
    expect(find.byTooltip('Pause'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('ko')]) {
    testWidgets('small screen, large text: ${locale.languageCode}', (
      tester,
    ) async {
      final ko = locale.languageCode == 'ko';
      await pumpApp(tester, locale: locale, textScale: 1.3, values: const {});
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(ko ? '시작' : 'Start'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(ko ? '조절' : 'Adjust'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      for (final page
          in ko ? ['타이머', '프리셋', '설정'] : ['Timer', 'Saved mixes', 'Settings']) {
        await tester.tap(find.byTooltip(page));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: page);
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await tester.scrollUntilVisible(tile('tone'), 100);
      await tester.tap(tile('tone'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(ko ? '두 음(좌우 차이)' : 'Two tones'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
