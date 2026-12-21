import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'api_client.dart';
import 'app_update.dart';
import 'brand.dart';
import 'l10n.dart';
import 'theme.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
    // Sideload path: GitHub Releases APK check (not Play in-app updates).
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      unawaited(maybePromptGithubUpdate(context));
    });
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
                onPressed: () => Navigator.pushNamed(context, '/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const EkdBrandMark(size: 64),
              const SizedBox(height: 12),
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
              const SizedBox(height: 24),
              FilledButton(
                onPressed: busy ? null : _openNewMeeting,
                child: Text(
                  busy ? l10n.t('home.creating') : l10n.t('home.newMeeting'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, '/join'),
                child: Text(l10n.t('home.join')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, '/schedule'),
                child: Text(l10n.t('home.schedule')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.pushNamed(context, '/auth'),
                child: Text(l10n.t('nav.signIn')),
              ),
              const SizedBox(height: 28),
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

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.createSession(email.text.trim(), password.text);
      if (!mounted) return;
      Navigator.pop(context);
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
        final t = localeController.l10n;
        return Scaffold(
          appBar: AppBar(title: Text(t.t('auth.title'))),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const EkdBrandMark(size: 48, centered: true),
              const SizedBox(height: 20),
              Text(t.t('auth.lead'), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              TextField(
                controller: email,
                decoration: InputDecoration(labelText: t.t('auth.email')),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                decoration: InputDecoration(labelText: t.t('auth.password')),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: EkdColors.maroon)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : _signIn,
                child: Text(busy ? t.t('auth.submitting') : t.t('auth.submit')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, '/join'),
                child: Text(t.t('auth.joinGuest')),
              ),
            ],
          ),
        );
      },
    );
  }
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final meeting = TextEditingController();
  final passcode = TextEditingController();
  String? error;

  @override
  void dispose() {
    meeting.dispose();
    passcode.dispose();
    super.dispose();
  }

  void _continue() {
    final id = parseMeetingId(meeting.text);
    if (id.isEmpty) {
      setState(() => error = localeController.l10n.t('join.needMeeting'));
      return;
    }
    activeJoin = JoinContext(
      meetingId: id,
      displayName: 'Guest',
      passcode: () {
        final fromField = passcode.text.trim();
        if (fromField.isNotEmpty) return fromField;
        final fromLink = parsePasscodeFromLink(meeting.text);
        return fromLink.isEmpty ? null : fromLink;
      }(),
    );
    Navigator.pushNamed(context, '/prejoin');
  }

  @override
  Widget build(BuildContext context) {
    final t = localeController.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(t.t('join.title'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const EkdBrandMark(size: 48, centered: true),
          const SizedBox(height: 20),
          Text(
            t.t('join.title'),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Paste a meeting link or ID. Passcode is optional. Guests do not need an account.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          TextField(
            controller: meeting,
            decoration: InputDecoration(
              labelText: t.t('join.meeting'),
              hintText: 'https://connect.ekddigital.com/join?meeting=…',
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passcode,
            decoration: InputDecoration(labelText: t.t('join.passcode')),
            obscureText: true,
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: EkdColors.maroon)),
          ],
          const SizedBox(height: 20),
          FilledButton(onPressed: _continue, child: Text(t.t('join.continue'))),
        ],
      ),
    );
  }
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String meetingIdMode = 'generate';
  String pmiDisplay = '';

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
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Set a title, start time, and duration.'),
              const SizedBox(height: 16),
              const TextField(decoration: InputDecoration(labelText: 'Title')),
              const SizedBox(height: 12),
              const TextField(
                decoration: InputDecoration(labelText: 'Start (local)'),
              ),
              const SizedBox(height: 12),
              const TextField(
                decoration: InputDecoration(labelText: 'Duration (minutes)'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Save draft (stub)'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PrejoinScreen extends StatefulWidget {
  const PrejoinScreen({super.key});

  @override
  State<PrejoinScreen> createState() => _PrejoinScreenState();
}

class _PrejoinScreenState extends State<PrejoinScreen> {
  late final TextEditingController name;
  late final TextEditingController passcode;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: activeJoin?.displayName ?? 'Guest');
    passcode = TextEditingController(text: activeJoin?.passcode ?? '');
  }

  @override
  void dispose() {
    name.dispose();
    passcode.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final ctx = activeJoin;
    if (ctx == null || ctx.meetingId.isEmpty) {
      setState(
        () => error =
            'No meeting selected. Go back and enter a meeting link or ID.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final pwd = passcode.text.trim().isEmpty ? null : passcode.text.trim();
      final res = await api.joinMeeting(
        ctx.meetingId,
        name.text.trim(),
        passcode: pwd,
      );
      activeJoin = JoinContext(
        meetingId: ctx.meetingId,
        displayName: name.text.trim(),
        participantId: res.participantId,
        passcode: pwd,
        roomToken: res.roomToken,
        mediaMode: res.media.mode,
        mediaUrl: res.media.url,
        isHost: res.isHost,
      );
      if (!mounted) return;
      if (res.state == 'admitted') {
        Navigator.pushNamed(context, '/room');
      } else {
        Navigator.pushNamed(context, '/lobby');
      }
    } catch (e) {
      setState(() {
        error = e is ApiException ? e.userMessage : e.toString();
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pre-join')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            activeJoin?.meetingId.isNotEmpty == true
                ? 'Meeting: ${activeJoin!.meetingId}'
                : 'No meeting selected',
          ),
          const SizedBox(height: 12),
          Container(
            height: 180,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: EkdColors.roomElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Camera preview (stub)',
              style: TextStyle(color: EkdColors.ivory),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Display name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passcode,
            decoration: const InputDecoration(
              labelText: 'Meeting passcode',
              hintText: 'From the invitation link or host',
            ),
            obscureText: true,
          ),
          const SizedBox(height: 12),
          const Text('Mic level'),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(
              value: 0.42,
              minHeight: 8,
              color: EkdColors.navy,
              backgroundColor: Color(0x331F1C18),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: const TextStyle(color: EkdColors.maroon)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : _join,
            child: Text(busy ? 'Joining…' : 'Join'),
          ),
        ],
      ),
    );
  }
}

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  Timer? timer;
  int waiting = 0;
  String? error;
  bool busy = false;
  bool isHost = false;

  @override
  void initState() {
    super.initState();
    isHost = activeJoin?.isHost == true;
    timer = Timer.periodic(const Duration(seconds: 2), (_) => _poll());
    _poll();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    final ctx = activeJoin;
    if (ctx == null || ctx.participantId.isEmpty) return;
    try {
      final st = await api.lobbyStatus(ctx.meetingId, ctx.participantId);
      if (!mounted) return;
      final host = st['is_host'] == true;
      ctx.isHost = host;
      setState(() {
        isHost = host;
        waiting = host ? (st['waiting_count'] as int? ?? 0) : 0;
      });
      if (st['state'] == 'admitted') {
        ctx.roomToken = st['room_token'] as String?;
        final media = st['media'] as Map<String, dynamic>?;
        ctx.mediaMode = media?['mode'] as String?;
        ctx.mediaUrl = media?['url'] as String?;
        timer?.cancel();
        Navigator.pushNamed(context, '/room');
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> _admit() async {
    final ctx = activeJoin;
    if (ctx == null || !isHost) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await api.admitLobby(ctx.meetingId);
      await _poll();
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lobby')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Waiting room — the host will let you in.'),
            const SizedBox(height: 16),
            const Text('Please wait — the host will let you in.'),
            if (isHost) Text('Waiting: $waiting'),
            if (error != null)
              Text(error!, style: const TextStyle(color: EkdColors.maroon)),
            const Spacer(),
            if (isHost)
              FilledButton(
                onPressed: busy ? null : _admit,
                child: Text(busy ? 'Admitting…' : 'Admit all'),
              ),
          ],
        ),
      ),
    );
  }
}

class AfterScreen extends StatelessWidget {
  const AfterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meeting ended')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Thanks for joining. Recording is available on desktop or a supported browser.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/',
                (route) => false,
              ),
              child: const Text('Back to home'),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
                title: const Text('Low-data mode'),
                subtitle: const Text(
                  'Prefer audio; keep video small when needed',
                ),
                value: true,
                onChanged: (_) {},
              ),
              const ListTile(
                title: Text('Media'),
                subtitle: Text(
                  'Camera and microphone use your device settings',
                ),
              ),
              const ListTile(
                title: Text('Notifications'),
                subtitle: Text('Meeting reminders and invites'),
              ),
              const ListTile(
                title: Text('Account deletion'),
                subtitle: Text('Request deletion of your EKD Connect account'),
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
