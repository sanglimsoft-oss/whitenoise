import 'package:flutter/material.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/app_info.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final korean = Localizations.localeOf(context).languageCode == 'ko';
    String t(String en, String ko) => korean ? ko : en;
    final name = t(AppInfo.nameEn, AppInfo.nameKo);
    return Scaffold(
      appBar: AppBar(title: Text(t('Settings', '설정'))),
      body: ListView(
        children: [
          ListTile(
            title: Text(t('About the sounds', '소리에 대하여')),
            subtitle: Text(
              t(
                'Every sound is synthesized by the app on your device. '
                    'No recordings are used and nothing is sent anywhere.',
                '모든 소리는 기기에서 앱이 직접 합성합니다. '
                    '녹음 파일을 쓰지 않고, 어디로도 보내지 않습니다.',
              ),
            ),
          ),
          ListTile(
            title: Text(t('Safety', '주의')),
            subtitle: Text(
              t(
                'This is not a medical device. Listening loudly for a long '
                    'time can harm your hearing.',
                '의료기기가 아닙니다. 큰 음량으로 오래 들으면 청력에 해로울 수 있습니다.',
              ),
            ),
          ),
          ListTile(
            title: Text(t('If sound stops overnight', '밤중에 소리가 끊기면')),
            subtitle: Text(
              t(
                'On some Android phones, turn off battery restrictions for '
                    'this app in the system settings.',
                '일부 안드로이드 폰은 시스템 설정에서 이 앱의 배터리 사용 제한을 꺼야 합니다.',
              ),
            ),
          ),
          const Divider(),
          AboutTiles(
            appName: name,
            sourceUrl: AppInfo.sourceUrl,
            organizationUrl: AppInfo.organizationUrl,
            supportEmail: AppInfo.supportEmail,
          ),
        ],
      ),
    );
  }
}
