import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio/providers.dart';
import 'features/home/home_page.dart';
import 'features/onboarding/onboarding_page.dart';

/// The one accent colour, a muted sand.
const accent = Color(0xFFC9B48A);

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return ThemeData(
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.neutral,
        ).copyWith(
          primary: dark ? accent : const Color(0xFF6E5A2E),
          onPrimary: dark ? const Color(0xFF1C1608) : Colors.white,
        ),
  );
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.read(prefsProvider).getBool('onboarded') ?? false;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      home: onboarded ? const HomePage() : const OnboardingPage(),
    );
  }
}
