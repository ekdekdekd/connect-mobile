import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../app_update.dart';
import '../l10n.dart';
import '../layout.dart';
import '../theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Meeting> meetings = [];
  String? error;
  bool busy = false;
  String pmiDisplay = '';
  Timer? _updateCheck;

  @override
  void initState() {
    super.initState();
    _load();
    // Sideload path: GitHub Releases APK check (not Play in-app updates).
    _updateCheck = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      unawaited(maybePromptGithubUpdate(context));
    });
  }

  @override
  void dispose() {
    _updateCheck?.cancel();
    super.dispose();
  }

  /// Opens a page and refreshes the meetings when it closes.
  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) await _load();
  }

  Future<void> _signOut() async {
    try {
      await api.deleteSession();
    } catch (_) {
      // Signed out on this device even when the server cannot be reached.
    }
    if (mounted) await _load();
  }

  Future<void> _load() async {
    // Meetings list requires an authenticated session; never call the
    // unscoped public dump path (server now rejects unauthenticated lists).
    if (accessToken == null || accessToken!.isEmpty) {
      if (mounted) {
        setState(() {
          meetings = [];
          pmiDisplay = '';
        });
      }
      return;
    }
    try {
      final items = await api.listMeetings();
      String pmi = '';
      try {
        final room = await api.getPersonalRoom();
        pmi = room.meetingIdDisplay.isNotEmpty
            ? room.meetingIdDisplay
            : room.meetingId;
      } catch (_) {}
      if (mounted) {
        setState(() {
          meetings = items;
          pmiDisplay = pmi;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          meetings = [];
          error =
              'Could not load meetings. Check your connection and try again.';
        });
      }
    }
  }

  Future<void> _openNewMeeting() async {
    final signedIn = accessToken != null && accessToken!.isNotEmpty;
    if (!signedIn) {
      await _startMeeting('generate');
      return;
    }
    final l10n = localeController.l10n;
    var mode = 'generate';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: Text(l10n.t('home.newMeetingDialogTitle')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.t('home.newMeetingDialogLead')),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t('schedule.meetingId'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  RadioListTile<String>(
                    dense: true,
                    title: Text(l10n.t('schedule.generateAuto')),
                    value: 'generate',
                    groupValue: mode,
                    onChanged: (v) => setLocal(() => mode = v ?? 'generate'),
                  ),
                  RadioListTile<String>(
                    dense: true,
                    title: Text(l10n.t('schedule.personalMeetingId')),
                    subtitle: Text(
                      pmiDisplay.isNotEmpty
                          ? pmiDisplay
                          : l10n.t('schedule.pmiNeedSignIn'),
                    ),
                    value: 'pmi',
                    groupValue: mode,
                    onChanged: pmiDisplay.isEmpty
                        ? null
                        : (v) => setLocal(() => mode = v ?? 'pmi'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l10n.t('home.cancel')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l10n.t('home.startMeeting')),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed == true) {
      await _startMeeting(mode);
    }
  }

  Future<void> _startMeeting(String meetingIdMode) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final mt = await api.createMeeting(
        'Instant meeting',
        lobbyEnabled: accessToken != null && accessToken!.isNotEmpty,
        meetingIdMode: meetingIdMode,
      );
      activeJoin = JoinContext(meetingId: mt.id, displayName: 'Host');
      if (!mounted) return;
      Navigator.pushNamed(context, '/prejoin');
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        final l10n = localeController.l10n;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('brand.product'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  l10n.t('brand.tagline'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: EkdColors.charcoal,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.t('nav.settings'),
                onPressed: () => _open('/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: PageBody(
            side: [
              Text(
                l10n.t('home.upcoming'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (meetings.isEmpty)
                Text(
                  l10n.t('home.emptyMeetings'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: EkdColors.charcoal.withValues(alpha: 0.7),
                  ),
                )
              else
                ...meetings.map(
                  (m) => _UpcomingTile(
                    title: m.title,
                    when: '${m.status} · ${m.id}',
                    meetingId: m.id,
                  ),
                ),
            ],
            children: [
              Text(
                l10n.t('home.lead'),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: EkdColors.charcoal.withValues(alpha: 0.8),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: EkdColors.maroon)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : _openNewMeeting,
                child: Text(
                  busy ? l10n.t('home.creating') : l10n.t('home.newMeeting'),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _open('/join'),
                      child: Text(l10n.t('home.join')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _open('/schedule'),
                      child: Text(l10n.t('home.schedule')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (accessToken?.isNotEmpty ?? false)
                TextButton(
                  onPressed: _signOut,
                  child: Text(l10n.t('nav.signOut')),
                )
              else
                OutlinedButton(
                  onPressed: () => _open('/auth'),
                  child: Text(l10n.t('nav.signIn')),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _UpcomingTile extends StatelessWidget {
  const _UpcomingTile({
    required this.title,
    required this.when,
    required this.meetingId,
  });
  final String title;
  final String when;
  final String meetingId;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(when),
      trailing: TextButton(
        onPressed: () {
          activeJoin = JoinContext(meetingId: meetingId, displayName: 'Guest');
          Navigator.pushNamed(context, '/prejoin');
        },
        child: Text(localeController.l10n.t('common.open')),
      ),
    );
  }
}
