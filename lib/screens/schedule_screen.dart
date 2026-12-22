import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../l10n.dart';
import '../layout.dart';
import '../theme.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String meetingIdMode = 'generate';
  String pmiDisplay = '';
  final title = TextEditingController(text: 'Team meeting');
  final passcode = TextEditingController();
  DateTime? start;
  bool lobby = true;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    passcode.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: start ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        start ?? now.add(const Duration(hours: 1)),
      ),
    );
    if (time == null || !mounted) return;
    setState(() {
      start = DateTime(day.year, day.month, day.day, time.hour, time.minute);
      error = null;
    });
  }

  String _startText(BuildContext context) {
    final at = start;
    if (at == null) return localeController.l10n.t('schedule.needStart');
    final text = MaterialLocalizations.of(context);
    return '${text.formatFullDate(at)}, '
        '${text.formatTimeOfDay(TimeOfDay.fromDateTime(at))}';
  }

  Future<void> _save() async {
    final l10n = localeController.l10n;
    final at = start;
    if (at == null) {
      setState(() => error = l10n.t('schedule.needStart'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final name = title.text.trim();
      final pmi = meetingIdMode == 'pmi';
      await api.createMeeting(
        name.isEmpty ? 'Team meeting' : name,
        lobbyEnabled: lobby,
        passcode: pmi ? null : passcode.text.trim(),
        meetingIdMode: meetingIdMode,
        startsAt: at,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.t('schedule.saved'))));
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is ApiException ? e.userMessage : e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (accessToken != null && accessToken!.isNotEmpty) {
      unawaited(() async {
        try {
          final room = await api.getPersonalRoom();
          final pmi = room.meetingIdDisplay.isNotEmpty
              ? room.meetingIdDisplay
              : room.meetingId;
          if (mounted) setState(() => pmiDisplay = pmi);
        } catch (_) {}
      }());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final l10n = localeController.l10n;
        final signedIn = accessToken != null && accessToken!.isNotEmpty;
        return Scaffold(
          appBar: AppBar(title: Text(l10n.t('nav.schedule'))),
          body: PageBody(
            side: [
              Text(
                l10n.t('schedule.meetingId'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('schedule.generateAuto')),
                value: 'generate',
                groupValue: meetingIdMode,
                onChanged: (v) =>
                    setState(() => meetingIdMode = v ?? 'generate'),
              ),
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('schedule.personalMeetingId')),
                subtitle: Text(
                  signedIn && pmiDisplay.isNotEmpty
                      ? pmiDisplay
                      : l10n.t('schedule.pmiNeedSignIn'),
                ),
                value: 'pmi',
                groupValue: meetingIdMode,
                onChanged: (!signedIn || pmiDisplay.isEmpty)
                    ? null
                    : (v) => setState(() => meetingIdMode = v ?? 'pmi'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('schedule.lobby')),
                value: lobby,
                onChanged: (v) => setState(() => lobby = v),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: EkdColors.maroon)),
              ],
              const SizedBox(height: 16),
              if (signedIn)
                FilledButton(
                  onPressed: busy ? null : _save,
                  child: Text(
                    l10n.t(busy ? 'schedule.saving' : 'schedule.save'),
                  ),
                )
              else
                FilledButton(
                  onPressed: () async {
                    await Navigator.pushNamed(context, '/auth');
                    if (mounted) setState(() {});
                  },
                  child: Text(l10n.t('schedule.signIn')),
                ),
            ],
            children: [
              TextField(
                controller: title,
                decoration: InputDecoration(labelText: l10n.t('schedule.title')),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.t('schedule.start'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickStart,
                icon: const Icon(Icons.event_outlined),
                label: Text(_startText(context)),
              ),
              if (meetingIdMode != 'pmi') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: passcode,
                  decoration: InputDecoration(
                    labelText: l10n.t('join.passcode'),
                  ),
                  obscureText: true,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
