import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client.dart';
import 'l10n.dart';

class PersonalRoomSettingsScreen extends StatefulWidget {
  const PersonalRoomSettingsScreen({super.key});

  @override
  State<PersonalRoomSettingsScreen> createState() =>
      _PersonalRoomSettingsScreenState();
}

class _PersonalRoomSettingsScreenState
    extends State<PersonalRoomSettingsScreen> {
  final _titleController = TextEditingController();
  final _passcodeController = TextEditingController();
  PersonalRoomSettings? _settings;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _lobbyEnabled = true;
  bool _requireAuth = false;
  bool _videoHostOn = true;
  bool _videoParticipantOn = true;
  bool _chatAccess = true;

  @override
  void initState() {
    super.initState();
    localeController.addListener(_onLocaleChanged);
    _load();
  }

  void _onLocaleChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    localeController.removeListener(_onLocaleChanged);
    _titleController.dispose();
    _passcodeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await api.getPersonalRoom();
      if (!mounted) return;
      setState(() {
        _apply(settings);
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException ? error.userMessage : error.toString();
        _loading = false;
      });
    }
  }

  void _apply(PersonalRoomSettings settings) {
    _settings = settings;
    _titleController.text = settings.title;
    _passcodeController.text = settings.passcode;
    _lobbyEnabled = settings.lobbyEnabled;
    _requireAuth = settings.requireAuth;
    _videoHostOn = settings.videoHostOn;
    _videoParticipantOn = settings.videoParticipantOn;
    _chatAccess = settings.chatAccess;
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() {
        _error = localeController.l10n.t('personalRoom.enterTitle');
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated = await api.updatePersonalRoom(
        title: title,
        passcode: _passcodeController.text.trim(),
        lobbyEnabled: _lobbyEnabled,
        requireAuth: _requireAuth,
        videoHostOn: _videoHostOn,
        videoParticipantOn: _videoParticipantOn,
        chatAccess: _chatAccess,
      );
      if (!mounted) return;
      setState(() {
        _apply(updated);
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localeController.l10n.t('personalRoom.saved'))),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException ? error.userMessage : error.toString();
        _saving = false;
      });
    }
  }

  Future<void> _copyInviteLink() async {
    final link = _settings?.inviteLink;
    if (link == null || link.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(localeController.l10n.t('personalRoom.linkCopied')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = localeController.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(t.t('personalRoom.title'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _settings == null
          ? _buildLoadError()
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                ListTile(
                  title: Text(t.t('personalRoom.roomId')),
                  subtitle: SelectableText(_settings!.meetingIdDisplay),
                  trailing: IconButton(
                    tooltip: t.t('personalRoom.copyInvite'),
                    onPressed: _copyInviteLink,
                    icon: const Icon(Icons.copy),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: t.t('personalRoom.titleLabel'),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _passcodeController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: t.t('personalRoom.passcode'),
                      helperText: t.t('personalRoom.passcodeHint'),
                    ),
                  ),
                ),
                SwitchListTile(
                  title: Text(t.t('personalRoom.lobby')),
                  value: _lobbyEnabled,
                  onChanged: (value) => setState(() => _lobbyEnabled = value),
                ),
                SwitchListTile(
                  title: Text(t.t('personalRoom.requireAuth')),
                  value: _requireAuth,
                  onChanged: (value) => setState(() => _requireAuth = value),
                ),
                SwitchListTile(
                  title: Text(t.t('personalRoom.hostVideo')),
                  value: _videoHostOn,
                  onChanged: (value) => setState(() => _videoHostOn = value),
                ),
                SwitchListTile(
                  title: Text(t.t('personalRoom.participantVideo')),
                  value: _videoParticipantOn,
                  onChanged: (value) =>
                      setState(() => _videoParticipantOn = value),
                ),
                SwitchListTile(
                  title: Text(t.t('personalRoom.chat')),
                  value: _chatAccess,
                  onChanged: (value) => setState(() => _chatAccess = value),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(t.t('personalRoom.save')),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildLoadError() {
    final t = localeController.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error ?? t.t('personalRoom.unavailable'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: Text(t.t('common.retry'))),
          ],
        ),
      ),
    );
  }
}
