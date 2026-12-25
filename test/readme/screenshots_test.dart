// Walks through the main screens with made-up data. To save them for the README:
// SHOTS=1 flutter test test/readme
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whitenoise/app.dart';

import '../fakes.dart';
import 'shot.dart';

// Playback keeps timers running, so pumps are explicit while sound plays.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(loadShotFonts);

  testWidgets('screenshots', (tester) async {
    usePhone(tester);
    final harness = await Harness.create();
    await tester.pumpWidget(
      ProviderScope(overrides: harness.overrides, child: const App()),
    );
    await tester.pumpAndSettle();
    for (final sound in ['heavyRain', 'campfire']) {
      await tester.scrollUntilVisible(find.byKey(ValueKey(sound)), 100);
      await tester.tap(find.byKey(ValueKey(sound)));
      await settle(tester);
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await settle(tester);
    await tester.tap(find.byTooltip('Play'));
    await settle(tester);
    await saveShot(tester, 'home');

    await tester.tap(find.byTooltip('Timer'));
    await settle(tester);
    await saveShot(tester, 'timer');

    await tester.pageBack();
    await settle(tester);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('tone')), -100);
    await tester.tap(find.byKey(const ValueKey('tone')));
    await settle(tester);
    await saveShot(tester, 'tone');

    await tester.pageBack();
    await settle(tester);
    await tester.tap(find.byTooltip('Pause'));
    await settle(tester);
  });
}
