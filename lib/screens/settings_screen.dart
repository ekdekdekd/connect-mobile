import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../app_update.dart';
import '../l10n.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final t = localeController.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(t.t('settings.title'))),
          body: ListView(
            children: [
              ListTile(
                title: Text(t.t('settings.language')),
                subtitle: Text(t.t('settings.languageHint')),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButtonFormField<AppLocale>(
                  value: localeController.locale,
                  decoration: InputDecoration(
                    labelText: t.t('settings.language'),
                  ),
                  items: [
                    for (final loc in AppLocale.values)
                      DropdownMenuItem(value: loc, child: Text(loc.label)),
                  ],
                  onChanged: (next) {
                    if (next != null) localeController.setLocale(next);
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.meeting_room_outlined),
                title: Text(t.t('settings.personalRoom')),
                subtitle: Text(t.t('settings.personalRoomHint')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamed(context, '/personal-room'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: Text(t.t('settings.lowData')),
                subtitle: Text(t.t('settings.lowDataHint')),
                value: lowDataMode,
                onChanged: (v) => setState(() => lowDataMode = v),
              ),
              const Divider(),
              ListTile(
                title: Text(t.t('update.settingsTitle')),
                subtitle: Text(
                  t
                      .t('update.currentVersion')
                      .replaceAll('{version}', kAppVersionName),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: FilledButton(
                  onPressed: () => unawaited(checkUpdatesManual(context)),
                  child: Text(t.t('update.checkNow')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
