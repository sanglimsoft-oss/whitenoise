import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whitenoise/app.dart';
import 'package:whitenoise/audio/audio_output.dart';
import 'package:whitenoise/audio/providers.dart';

class FakeOutput implements AudioOutput {
  final controller = StreamController<AudioEvent>.broadcast(sync: true);
  final blocks = <Int16List>[];
  bool allow = true;
  VoidCallback need = () {};

  @override
  set onNeedData(VoidCallback callback) => need = callback;

  @override
  Stream<AudioEvent> get events => controller.stream;

  @override
  Future<bool> activate() async => allow;

  @override
  Future<void> feed(Int16List samples) async => blocks.add(samples);

  @override
  Future<void> deactivate() async {}
}

class Harness {
  Harness(this.output, this.prefs);

  final FakeOutput output;
  final SharedPreferences prefs;
  DateTime now = DateTime(2026, 1, 1, 23);
  final awake = <bool>[];

  List<Override> get overrides => [
    prefsProvider.overrideWithValue(prefs),
    audioOutputProvider.overrideWithValue(output),
    clockProvider.overrideWithValue(() => now),
    loopLoaderProvider.overrideWithValue(
      (_) async => Float32List.fromList(List.filled(441, 0.2)),
    ),
    keepAwakeProvider.overrideWithValue((on) async => awake.add(on)),
  ];

  static Future<Harness> create([
    Map<String, Object> values = const {'onboarded': true},
  ]) async {
    SharedPreferences.setMockInitialValues(values);
    return Harness(FakeOutput(), await SharedPreferences.getInstance());
  }
}

Future<Harness> pumpApp(
  WidgetTester tester, {
  Map<String, Object> values = const {'onboarded': true},
  Size size = const Size(360, 640),
  Locale locale = const Locale('en'),
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher
    ..localesTestValue = [locale]
    ..textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  final harness = await Harness.create(values);
  await tester.pumpWidget(
    ProviderScope(overrides: harness.overrides, child: const App()),
  );
  await tester.pumpAndSettle();
  return harness;
}
