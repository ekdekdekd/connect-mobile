import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';

import '../api_client.dart';
import '../theme.dart';
import 'live_session.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  LiveSession? session;
  bool chatOpen = false;
  final chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final ctx = activeJoin;
    final s = LiveSession(
      displayName: ctx?.displayName ?? 'Guest',
      participantId: ctx?.participantId ?? '',
    );
    session = s;
    s.addListener(_onUpdate);
    s.connect(
      mediaMode: ctx?.mediaMode,
      mediaUrl: ctx?.mediaUrl,
      roomToken: ctx?.roomToken,
    );
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    session?.removeListener(_onUpdate);
    session?.dispose();
    chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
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
                  Flexible(
                    child: Text(
                      s?.status ?? meetingId,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: EkdColors.lightGold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: _buildStage(s)),
                  if (chatOpen) _buildChat(s),
                ],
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
                    label: (s?.muted ?? true) ? 'Unmute' : 'Mute',
                    onTap: () => s?.toggleMute(),
                  ),
                  _RoomChip(
                    label: (s?.cameraOff ?? true) ? 'Camera on' : 'Camera off',
                    onTap: () => s?.toggleCamera(),
                  ),
                  _RoomChip(
                    label: (s?.handUp ?? false) ? 'Lower' : 'Hand',
                    onTap: () => s?.toggleHand(),
                  ),
                  _RoomChip(
                    label: 'Chat',
                    onTap: () => setState(() => chatOpen = !chatOpen),
                  ),
                  _RoomChip(
                    label: 'Copy diagnostics',
                    onTap: s == null ? null : () => _copyDiagnostics(s),
                  ),
                  _RoomChip(
                    label: 'Leave',
                    danger: true,
                    onTap: () async {
                      await s?.disconnect();
                      activeJoin = null;
                      if (!context.mounted) return;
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

  Widget _buildStage(LiveSession? s) {
    if (s == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final local = s.room?.localParticipant;
    final remotes = s.remotes;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (s.mediaPending)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              s.status,
              textAlign: TextAlign.center,
              style: const TextStyle(color: EkdColors.ivory),
            ),
          ),
        _participantCard(
          label: s.displayName,
          muted: s.muted,
          cameraOff: s.cameraOff,
          handUp: s.handUp,
          videoTrack: _firstVideo(local?.videoTrackPublications),
          isLocal: true,
        ),
        for (final p in remotes)
          _participantCard(
            label: p.name.isNotEmpty ? p.name : p.identity,
            muted: s.remoteMuted[p.identity] ?? true,
            cameraOff: s.remoteCamOff[p.identity] ?? true,
            handUp: s.hands[p.identity] ?? false,
            videoTrack: _firstVideo(p.videoTrackPublications),
            isLocal: false,
          ),
      ],
    );
  }

  Widget _participantCard({
    required String label,
    required bool muted,
    required bool cameraOff,
    required bool handUp,
    required VideoTrack? videoTrack,
    required bool isLocal,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      height: 200,
      decoration: BoxDecoration(
        color: EkdColors.roomElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EkdColors.gold.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!cameraOff && videoTrack != null)
            VideoTrackRenderer(videoTrack)
          else
            Center(
              child: Text(
                label,
                style: const TextStyle(
                  color: EkdColors.ivory,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(color: EkdColors.ivory),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (muted)
                    const Text('Muted', style: TextStyle(color: EkdColors.ivory, fontSize: 12)),
                  if (handUp) const Text(' ✋'),
                  if (isLocal)
                    const Text(' · you', style: TextStyle(color: EkdColors.lightGold, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChat(LiveSession? s) {
    return Container(
      width: 260,
      color: EkdColors.roomSurface,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Chat',
                style: TextStyle(color: EkdColors.ivory, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (s?.mediaPending == true)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'Messages stay on this device until media is connected.',
                style: TextStyle(color: EkdColors.ivory, fontSize: 12),
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: s?.chatMessages.length ?? 0,
              itemBuilder: (context, i) {
                final m = s!.chatMessages[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.name,
                        style: const TextStyle(
                          color: EkdColors.lightGold,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      Text(m.text, style: const TextStyle(color: EkdColors.ivory)),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: chatCtrl,
                    style: const TextStyle(color: EkdColors.ivory),
                    decoration: const InputDecoration(
                      hintText: 'Message',
                      hintStyle: TextStyle(color: Colors.white54),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _sendChat(),
                  ),
                ),
                IconButton(
                  onPressed: _sendChat,
                  icon: const Icon(Icons.send, color: EkdColors.gold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _sendChat() {
    final text = chatCtrl.text;
    chatCtrl.clear();
    session?.sendChat(text);
  }

  Future<void> _copyDiagnostics(LiveSession s) async {
    try {
      final report = await s.createMediaDiagnosticsJson();
      await Clipboard.setData(ClipboardData(text: report));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Network diagnostics copied to clipboard.'),
        ),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not copy network diagnostics: $error')),
      );
    }
  }

  VideoTrack? _firstVideo(Iterable<dynamic>? pubs) {
    if (pubs == null) return null;
    for (final pub in pubs) {
      final track = pub.track;
      final muted = pub.muted == true;
      if (track is VideoTrack && !muted) return track;
    }
    return null;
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
