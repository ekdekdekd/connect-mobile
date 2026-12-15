import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'api_client.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await api.listMeetings();
      if (mounted) setState(() => meetings = items);
    } catch (_) {
      if (mounted) {
        setState(() {
          meetings = [];
          error = 'API offline — use Join with mtg_demo when server is up.';
        });
      }
    }
  }

  Future<void> _newMeeting() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final mt = await api.createMeeting('Instant meeting');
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
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('EKD Connect', style: TextStyle(fontWeight: FontWeight.w700)),
            Text(
              'Where everyone has a place.',
              style: TextStyle(fontSize: 12, color: EkdColors.charcoal),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'EKD Connect',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: EkdColors.brown,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Join from your phone without losing the same lobby, controls, and notices as web and desktop.',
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
            onPressed: busy ? null : _newMeeting,
            child: Text(busy ? 'Creating…' : 'New meeting'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, '/join'),
            child: const Text('Join'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, '/schedule'),
            child: const Text('Schedule'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, '/auth'),
            child: const Text('Sign in'),
          ),
          const SizedBox(height: 28),
          Text('Upcoming', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (meetings.isEmpty)
            const _UpcomingTile(
              title: 'Sunday leadership huddle',
              when: 'mtg_demo',
              meetingId: 'mtg_demo',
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
        child: const Text('Open'),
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
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Guests can still join by link without an account (MTG-002). Dev sessions issue real bearer tokens.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: email,
              decoration: const InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              decoration: const InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(error!, style: const TextStyle(color: EkdColors.maroon)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: busy ? null : _signIn,
              child: Text(busy ? 'Signing in…' : 'Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final meeting = TextEditingController(text: 'mtg_demo');
  final passcode = TextEditingController();

  @override
  void dispose() {
    meeting.dispose();
    passcode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Paste a meeting link or ID. Passcode optional (MTG-012).'),
            const SizedBox(height: 16),
            TextField(
              controller: meeting,
              decoration: const InputDecoration(labelText: 'Meeting link or ID'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: passcode,
              decoration: const InputDecoration(labelText: 'Passcode (optional)'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                activeJoin = JoinContext(
                  meetingId: parseMeetingId(meeting.text),
                  displayName: 'Guest',
                  passcode: passcode.text.isEmpty ? null : passcode.text,
                );
                Navigator.pushNamed(context, '/prejoin');
              },
              child: const Text('Continue to pre-join'),
            ),
          ],
        ),
      ),
    );
  }
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schedule')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Title, time zone, duration (MTG-011).'),
          const SizedBox(height: 16),
          const TextField(decoration: InputDecoration(labelText: 'Title')),
          const SizedBox(height: 12),
          const TextField(decoration: InputDecoration(labelText: 'Start (local)')),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(labelText: 'Duration (minutes)'),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Save draft (stub)'),
          ),
        ],
      ),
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
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: activeJoin?.displayName ?? 'Guest');
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final ctx = activeJoin ??
        JoinContext(meetingId: 'mtg_demo', displayName: name.text.trim());
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final res = await api.joinMeeting(
        ctx.meetingId,
        name.text.trim(),
        passcode: ctx.passcode,
      );
      activeJoin = JoinContext(
        meetingId: ctx.meetingId,
        displayName: name.text.trim(),
        participantId: res.participantId,
        passcode: ctx.passcode,
        roomToken: res.roomToken,
        mediaMode: res.media.mode,
        mediaUrl: res.media.url,
      );
      if (!mounted) return;
      if (res.state == 'admitted') {
        Navigator.pushNamed(context, '/room');
      } else {
        Navigator.pushNamed(context, '/lobby');
      }
    } catch (e) {
      setState(() => error = e.toString());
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
          Text('Meeting: ${activeJoin?.meetingId ?? 'mtg_demo'}'),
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

  @override
  void initState() {
    super.initState();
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
      setState(() => waiting = st['waiting_count'] as int? ?? 0);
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
    if (ctx == null) return;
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
            const Text('Waiting room default for guests (MTG-014).'),
            const SizedBox(height: 16),
            const Text('Please wait — the host will let you in.'),
            Text('Waiting: $waiting'),
            if (error != null)
              Text(error!, style: const TextStyle(color: EkdColors.maroon)),
            const Spacer(),
            FilledButton(
              onPressed: busy ? null : _admit,
              child: Text(busy ? 'Admitting…' : 'Admit all (host / dev)'),
            ),
          ],
        ),
      ),
    );
  }
}

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  bool muted = true;
  bool cameraOff = true;
  bool handRaised = false;

  @override
  Widget build(BuildContext context) {
    final mode = activeJoin?.mediaMode ?? '—';
    final meetingId = activeJoin?.meetingId ?? '—';
    return Scaffold(
      backgroundColor: EkdColors.roomBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: EkdColors.roomSurface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Text(
                    'EKD Connect',
                    style: TextStyle(
                      color: EkdColors.ivory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'LiveKit: $mode',
                    style: const TextStyle(color: EkdColors.lightGold, fontSize: 12),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: EkdColors.roomElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: EkdColors.gold, width: 2),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Active speaker',
                        style: TextStyle(
                          color: EkdColors.ivory,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mode == 'live'
                            ? 'Room token ready — attach livekit_client (MSC-035 #2).'
                            : 'Placeholder token. Meeting $meetingId. Recording not on phone (MTG-361).',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: EkdColors.ivory),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              color: EkdColors.roomSurface,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _RoomChip(
                    label: muted ? 'Unmute' : 'Mute',
                    onTap: () => setState(() => muted = !muted),
                  ),
                  _RoomChip(
                    label: cameraOff ? 'Camera on' : 'Camera off',
                    onTap: () => setState(() => cameraOff = !cameraOff),
                  ),
                  _RoomChip(
                    label: handRaised ? 'Lower' : 'Hand',
                    onTap: () => setState(() => handRaised = !handRaised),
                  ),
                  const _RoomChip(label: 'Chat'),
                  const _RoomChip(label: 'People'),
                  _RoomChip(
                    label: 'Leave',
                    danger: true,
                    onTap: () {
                      activeJoin = null;
                      Navigator.pushNamedAndRemoveUntil(
                        context,
                        '/after',
                        (route) => route.isFirst,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomChip extends StatelessWidget {
  const _RoomChip({required this.label, this.onTap, this.danger = false});
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 72, minHeight: 48),
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: EkdColors.ivory,
          side: BorderSide(
            color: danger
                ? EkdColors.ivory.withValues(alpha: 0.55)
                : EkdColors.ivory.withValues(alpha: 0.25),
          ),
          backgroundColor: danger ? EkdColors.maroon : Colors.transparent,
        ),
        child: Text(label),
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
              'Hosts who need to record should use desktop or a supported browser (MTG-361).',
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
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Low-data mode'),
            subtitle: const Text('Audio + optional small video (MTG-302)'),
            value: true,
            onChanged: (_) {},
          ),
          const ListTile(
            title: Text('LiveKit Flutter SDK'),
            subtitle: Text(
              'MTG-343 / MSC-035 — pin livekit_client after credentials (see web docs/proofs)',
            ),
          ),
          const ListTile(
            title: Text('Notifications'),
            subtitle: Text('Push stubs — APNs/FCM later (MTG-351)'),
          ),
          const ListTile(
            title: Text('Account deletion'),
            subtitle: Text('Required in-app before store submission (MTG-357)'),
          ),
        ],
      ),
    );
  }
}
