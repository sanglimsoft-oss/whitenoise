import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import 'providers.dart';
import 'timer_setting.dart';

const int presetSlots = 6;

class SavedMix {
  const SavedMix(this.preset, this.timer);

  final Preset preset;
  final TimerSetting timer;

  String encode() => jsonEncode({...preset.toJson(), 'timer': timer.encode()});

  static SavedMix? decode(String text) {
    if (text.isEmpty) return null;
    try {
      final json = jsonDecode(text) as Map<String, Object?>;
      return SavedMix(
        Preset.fromJson(json),
        TimerSetting.decode(json['timer'] as String?),
      );
    } on Object {
      return null;
    }
  }
}

final presetsProvider = NotifierProvider<PresetsController, List<SavedMix?>>(
  PresetsController.new,
);

class PresetsController extends Notifier<List<SavedMix?>> {
  @override
  List<SavedMix?> build() {
    final saved = ref.read(prefsProvider).getStringList('presets') ?? const [];
    return [
      for (var i = 0; i < presetSlots; i++)
        i < saved.length ? SavedMix.decode(saved[i]) : null,
    ];
  }

  void set(int slot, SavedMix? mix) {
    state = [...state]..[slot] = mix;
    ref.read(prefsProvider).setStringList('presets', [
      for (final m in state) m?.encode() ?? '',
    ]);
  }
}
