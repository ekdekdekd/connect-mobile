import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../theme.dart';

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
