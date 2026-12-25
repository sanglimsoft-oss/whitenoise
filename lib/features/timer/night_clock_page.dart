import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:whitenoise_core/whitenoise_core.dart';

import '../../audio/player.dart';
import '../../audio/providers.dart';
import '../../core/strings.dart';
import '../home/dock.dart';

/// A dim clock on black. A tap returns.
class NightClockPage extends ConsumerStatefulWidget {
  const NightClockPage({super.key});

  @override
  ConsumerState<NightClockPage> createState() => _NightClockPageState();
}

class _NightClockPageState extends ConsumerState<NightClockPage> {
  late final Future<void> Function(bool) _keepAwake = ref.read(
    keepAwakeProvider,
  );

  @override
  void initState() {
    super.initState();
    _keepAwake(true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _keepAwake(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(playerProvider);
    // Once the sound has ended the phone may sleep again.
    ref.listen(playerProvider.select((s) => s.playback), (previous, next) {
      if (next == PlaybackState.stopped) {
        _keepAwake(false);
      } else if (previous == PlaybackState.stopped) {
        _keepAwake(true);
      }
    });
    return Scaffold(
      backgroundColor: Colors.black,
      body: Semantics(
        button: true,
        label: context.t('Close night clock', '검은 화면 닫기'),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: SizedBox.expand(
            child: Ticking(
              active: true,
              builder: (context) {
                final now = ref.read(clockProvider)();
                final left = state.sleep?.remaining(now);
                // Moves a little every minute to spare OLED screens.
                return Align(
                  alignment: Alignment(
                    (now.minute % 5 - 2) * 0.08,
                    (now.minute % 7 - 3) * 0.06,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatClock(now.hour, now.minute),
                          style: const TextStyle(
                            color: Color(0xFF5A5A5A),
                            fontSize: 64,
                            fontWeight: FontWeight.w200,
                          ),
                        ),
                      ),
                      if (left != null)
                        Text(
                          formatDuration(left),
                          style: const TextStyle(color: Color(0xFF3A3A3A)),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
