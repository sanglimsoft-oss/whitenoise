import 'package:flutter_test/flutter_test.dart';
import 'package:whitenoise/audio/timer_setting.dart';

void main() {
  test('a five minute nap timer is saved and runs', () {
    final setting = TimerSetting.decode(const TimerSetting.minutes(5).encode());
    expect(setting.minutes, 5);
    final start = DateTime.utc(2026);
    final timer = setting.start(start, fadeMinutes: 10);
    expect(timer.endsAt, start.add(const Duration(minutes: 5)));
    expect(timer.fade, const Duration(minutes: 5));
    expect(TimerSetting.decode('m4').minutes, 30);
  });
}
