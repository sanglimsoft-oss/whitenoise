import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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
          ListTile(
            title: Text(t('Source code', '소스 코드')),
            subtitle: const Text(AppInfo.sourceUrl),
            onTap: () => _open(context, Uri.parse(AppInfo.sourceUrl)),
          ),
          ListTile(
            title: Text(t('More open-source apps', '다른 오픈소스 앱')),
            subtitle: const Text(AppInfo.organizationUrl),
            onTap: () => _open(context, Uri.parse(AppInfo.organizationUrl)),
          ),
          ListTile(
            title: Text(t('Contact', '문의')),
            subtitle: const Text(AppInfo.supportEmail),
            onTap: () => _open(
              context,
              Uri(
                scheme: 'mailto',
                path: AppInfo.supportEmail,
                query: 'subject=${Uri.encodeComponent(name)}',
              ),
            ),
          ),
          ListTile(
            title: Text(t('Open-source licenses', '오픈소스 라이선스')),
            onTap: () =>
                showLicensePage(context: context, applicationName: name),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text(uri.scheme == 'mailto' ? uri.path : '$uri')),
      );
    }
  }
}
