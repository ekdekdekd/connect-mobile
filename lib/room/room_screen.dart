import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../app_update.dart';
import '../api_client.dart';
import '../layout.dart';
import '../theme.dart';
import 'chat_panel.dart';
import 'gallery.dart';
import 'live_session.dart';
import 'participant_tile.dart';
import 'room_button.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  LiveSession? session;
  bool chatOpen = false;

  @override
  void initState() {
    super.initState();
    // After this frame: the banner above must not rebuild during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) inMeeting.value = true;
    });
    final ctx = activeJoin;
    final s = LiveSession(
      displayName: ctx?.displayName ?? 'Guest',
      participantId: ctx?.participantId ?? '',
      preferMuted: !(ctx?.microphoneOn ?? false),
      preferCameraOff: !(ctx?.cameraOn ?? false),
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
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => inMeeting.value = false,
    );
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
              child: LayoutBuilder(
                builder: (context, box) {
                  // On phones the chat covers the pictures instead of
                  // squeezing them into a strip.
                  final beside = box.maxWidth >= kWideLayout;
                  return Row(
                    children: [
                      if (beside || !chatOpen) Expanded(child: _buildStage(s)),
                      if (chatOpen && beside)
                        SizedBox(width: 320, child: ChatPanel(session: s)),
                      if (chatOpen && !beside)
                        Expanded(child: ChatPanel(session: s)),
                    ],
                  );
                },
              ),
            ),
            _buildControls(s),
          ],
        ),
      ),
    );
  }

  Widget _buildControls(LiveSession? s) {
    final muted = s?.muted ?? true;
    final cameraOff = s?.cameraOff ?? true;
    return Container(
      color: EkdColors.roomSurface,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Row(
            children: [
              RoomButton(
                icon: muted ? Icons.mic_off : Icons.mic,
                label: muted ? 'Unmute' : 'Mute',
                onTap: () => s?.toggleMute(),
              ),
              RoomButton(
                icon: cameraOff ? Icons.videocam_off : Icons.videocam,
                label: cameraOff ? 'Start video' : 'Stop video',
                onTap: () => s?.toggleCamera(),
              ),
              RoomButton(
                icon: Icons.chat_bubble_outline,
                label: 'Chat',
                selected: chatOpen,
                onTap: () => setState(() => chatOpen = !chatOpen),
              ),
              RoomButton(
                icon: Icons.more_horiz,
                label: 'More',
                selected: (s?.handUp ?? false) || (s?.sharing ?? false),
                onTap: s == null ? null : () => _showMore(s),
              ),
              RoomButton(
                icon: Icons.call_end,
                label: 'Leave',
                danger: true,
                onTap: _leave,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _leave() async {
    await session?.disconnect();
    activeJoin = null;
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/after',
      (route) => route.isFirst,
    );
  }

  Future<void> _showMore(LiveSession s) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: EkdColors.roomSurface,
      isScrollControlled: true,
      builder: (sheet) {
        Widget action(IconData icon, String label, VoidCallback? onTap) {
          final color = EkdColors.ivory.withValues(
            alpha: onTap == null ? .5 : 1,
          );
          return ListTile(
            leading: Icon(icon, color: color),
            title: Text(label, style: TextStyle(color: color)),
            onTap: onTap == null
                ? null
                : () {
                    Navigator.pop(sheet);
                    onTap();
                  },
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final (emoji, name) in const [
                      ('👏', 'Clap'),
                      ('👍', 'Like'),
                      ('❤️', 'Love'),
                      ('😂', 'Laugh'),
                      ('🎉', 'Celebrate'),
                    ])
                      IconButton(
                        tooltip: name,
                        onPressed: () {
                          Navigator.pop(sheet);
                          _runRoomAction(() => s.sendReaction(emoji));
                        },
                        icon: Text(emoji, style: const TextStyle(fontSize: 26)),
                      ),
                  ],
                ),
                action(
                  Icons.back_hand_outlined,
                  s.handUp ? 'Lower hand' : 'Raise hand',
                  () => _runRoomAction(s.toggleHand),
                ),
                action(
                  Icons.screen_share_outlined,
                  !Platform.isAndroid
                      ? 'Screen sharing is not available on iPhone yet'
                      : s.sharing
                      ? 'Stop sharing'
                      : 'Share screen',
                  Platform.isAndroid
                      ? () => _runRoomAction(s.toggleScreenShare)
                      : null,
                ),
                action(
                  Icons.network_check,
                  'Copy network diagnostics',
                  () => _copyDiagnostics(s),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStage(LiveSession? s) {
    if (s == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final local = s.room?.localParticipant;
    final remotes = s.remotes;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          if (s.mediaActionError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                s.mediaActionError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (s.mediaPending)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                s.status,
                textAlign: TextAlign.center,
                style: const TextStyle(color: EkdColors.ivory),
              ),
            ),
          Expanded(
            child: Gallery(
              color: EkdColors.ivory,
              tiles: [
                ParticipantTile(
                  label: s.displayName,
                  muted: s.muted,
                  cameraOff: s.cameraOff,
                  handUp: s.handUp,
                  videoTrack: _firstVideo(local?.videoTrackPublications),
                  isScreenShare: _hasScreenShare(local?.videoTrackPublications),
                  reaction:
                      s.reactions[local?.identity] ??
                      s.reactions[s.participantId] ??
                      s.reactions['local'],
                  isLocal: true,
                ),
                for (final p in remotes)
                  ParticipantTile(
                    label: p.name.isNotEmpty ? p.name : p.identity,
                    muted: s.remoteMuted[p.identity] ?? true,
                    cameraOff: s.remoteCamOff[p.identity] ?? true,
                    handUp: s.hands[p.identity] ?? false,
                    videoTrack: _firstVideo(p.videoTrackPublications),
                    isScreenShare: _hasScreenShare(p.videoTrackPublications),
                    reaction: s.reactions[p.identity],
                    isLocal: false,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _runRoomAction(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Meeting action failed: $error')));
    }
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
    VideoTrack? camera;
    for (final pub in pubs) {
      final track = pub.track;
      final muted = pub.muted == true;
      if (track is! VideoTrack || muted) continue;
      if (pub.source == TrackSource.screenShareVideo) return track;
      camera ??= track;
    }
    return camera;
  }

  bool _hasScreenShare(Iterable<dynamic>? pubs) {
    return pubs?.any(
          (pub) =>
              pub.source == TrackSource.screenShareVideo &&
              pub.track is VideoTrack &&
              pub.muted != true,
        ) ??
        false;
  }
}
