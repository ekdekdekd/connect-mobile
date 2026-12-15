import 'package:material_ui/material_ui.dart';
import 'theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pushNamed(context, '/prejoin'),
            child: const Text('New meeting'),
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
          const _UpcomingTile(
            title: 'Sunday leadership huddle',
            when: 'Today · 19:00 local',
          ),
          const _UpcomingTile(
            title: 'AV rehearsal',
            when: 'Tomorrow · 10:30 local',
          ),
        ],
      ),
    );
  }
}

class _UpcomingTile extends StatelessWidget {
  const _UpcomingTile({required this.title, required this.when});
  final String title;
  final String when;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(when),
      trailing: TextButton(
        onPressed: () => Navigator.pushNamed(context, '/prejoin'),
        child: const Text('Open'),
      ),
    );
  }
}

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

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
              'Guests can still join by link without an account (MTG-002).',
            ),
            const SizedBox(height: 16),
            const TextField(
              decoration: InputDecoration(labelText: 'Email'),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            const TextField(
              decoration: InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Continue (stub)'),
            ),
          ],
        ),
      ),
    );
  }
}

class JoinScreen extends StatelessWidget {
  const JoinScreen({super.key});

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
            const TextField(
              decoration: InputDecoration(labelText: 'Meeting link or ID'),
            ),
            const SizedBox(height: 12),
            const TextField(
              decoration: InputDecoration(labelText: 'Passcode (optional)'),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, '/prejoin'),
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
          const TextField(
            decoration: InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(labelText: 'Start (local)'),
          ),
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

class PrejoinScreen extends StatelessWidget {
  const PrejoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pre-join')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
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
          const TextField(
            decoration: InputDecoration(labelText: 'Display name'),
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
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pushNamed(context, '/lobby'),
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({super.key});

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
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.pushNamed(context, '/room'),
              child: const Text('Enter room (dev)'),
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
    return Scaffold(
      backgroundColor: EkdColors.roomBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: EkdColors.roomSurface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: const Row(
                children: [
                  Text(
                    'EKD Connect',
                    style: TextStyle(
                      color: EkdColors.ivory,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'Connection: Good',
                    style: TextStyle(color: EkdColors.lightGold, fontSize: 12),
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
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Active speaker',
                        style: TextStyle(
                          color: EkdColors.ivory,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Mobile core shell (MTG-345). Recording not offered on phone in R1 (MTG-361).',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: EkdColors.ivory),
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
                    onTap: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/after',
                      (route) => route.isFirst,
                    ),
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

