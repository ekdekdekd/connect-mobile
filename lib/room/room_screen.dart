import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../api_client.dart';
import '../layout.dart';
import '../theme.dart';
import 'live_session.dart';
import 'protocol.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  LiveSession? session;
  bool chatOpen = false;
  MeetingChatMessage? replyTo;
  final chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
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
              child: LayoutBuilder(
                builder: (context, box) {
                  // On phones the chat covers the pictures instead of
                  // squeezing them into a strip.
                  final beside = box.maxWidth >= kWideLayout;
                  return Row(
                    children: [
                      if (beside || !chatOpen) Expanded(child: _buildStage(s)),
                      if (chatOpen && beside)
                        SizedBox(width: 320, child: _buildChat(s)),
                      if (chatOpen && !beside) Expanded(child: _buildChat(s)),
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
              _RoomButton(
                icon: muted ? Icons.mic_off : Icons.mic,
                label: muted ? 'Unmute' : 'Mute',
                onTap: () => s?.toggleMute(),
              ),
              _RoomButton(
                icon: cameraOff ? Icons.videocam_off : Icons.videocam,
                label: cameraOff ? 'Start video' : 'Stop video',
                onTap: () => s?.toggleCamera(),
              ),
              _RoomButton(
                icon: Icons.chat_bubble_outline,
                label: 'Chat',
                selected: chatOpen,
                onTap: () => setState(() => chatOpen = !chatOpen),
              ),
              _RoomButton(
                icon: Icons.more_horiz,
                label: 'More',
                selected: (s?.handUp ?? false) || (s?.sharing ?? false),
                onTap: s == null ? null : () => _showMore(s),
              ),
              _RoomButton(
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
          final color = EkdColors.ivory.withValues(alpha: onTap == null ? .5 : 1);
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
        _participantCard(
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
          _participantCard(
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

  Widget _participantCard({
    required String label,
    required bool muted,
    required bool cameraOff,
    required bool handUp,
    required VideoTrack? videoTrack,
    required bool isScreenShare,
    required String? reaction,
    required bool isLocal,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: EkdColors.roomElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EkdColors.gold.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if ((!cameraOff || isScreenShare) && videoTrack != null)
            VideoTrackRenderer(
              videoTrack,
              // People fill their tile; a shared screen is shown whole.
              fit: isScreenShare ? VideoViewFit.contain : VideoViewFit.cover,
            )
          else
            Center(
              child: FractionallySizedBox(
                heightFactor: 0.45,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: EkdColors.navy,
                      shape: BoxShape.circle,
                    ),
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          label.trim().isEmpty
                              ? '?'
                              : label.trim().characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: EkdColors.ivory,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (reaction != null)
            Positioned(
              top: 12,
              right: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(reaction, style: const TextStyle(fontSize: 24)),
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
                      isLocal ? '$label (you)' : label,
                      style: const TextStyle(
                        color: EkdColors.ivory,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (muted)
                    const Icon(
                      Icons.mic_off,
                      semanticLabel: 'Muted',
                      size: 14,
                      color: EkdColors.ivory,
                    ),
                  if (handUp) const Text(' ✋'),
                  if (isScreenShare)
                    const Icon(
                      Icons.screen_share,
                      semanticLabel: 'Sharing screen',
                      size: 14,
                      color: EkdColors.lightGold,
                    ),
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
      color: EkdColors.roomSurface,
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Chat',
                style: TextStyle(
                  color: EkdColors.ivory,
                  fontWeight: FontWeight.w700,
                ),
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
                      if (m.replyTo != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 4),
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: EkdColors.roomElevated,
                            border: Border(
                              left: BorderSide(color: EkdColors.gold, width: 2),
                            ),
                          ),
                          child: Text(
                            '${m.replyTo!.name}: ${m.replyTo!.text}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: EkdColors.ivory,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      Text(
                        m.name,
                        style: const TextStyle(
                          color: EkdColors.lightGold,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        m.text,
                        style: const TextStyle(color: EkdColors.ivory),
                      ),
                      TextButton(
                        onPressed: () => setState(() => replyTo = m),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(40, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Reply'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (replyTo != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Replying to ${replyTo!.name}: ${replyTo!.text}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: EkdColors.lightGold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cancel reply',
                    onPressed: () => setState(() => replyTo = null),
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: EkdColors.ivory,
                    ),
                  ),
                ],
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
                  tooltip: 'Insert emoji',
                  onPressed: _insertEmoji,
                  icon: const Icon(
                    Icons.emoji_emotions_outlined,
                    color: EkdColors.gold,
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
    final quoted = replyTo;
    chatCtrl.clear();
    setState(() => replyTo = null);
    session?.sendChat(
      text,
      replyTo: quoted == null
          ? null
          : ChatReplyTo(id: quoted.id, name: quoted.name, text: quoted.text),
    );
  }

  void _insertEmoji() {
    const emoji = '😊';
    final value = chatCtrl.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : value.text.length;
    chatCtrl.value = TextEditingValue(
      text: value.text.replaceRange(start, end, emoji),
      selection: TextSelection.collapsed(offset: start + emoji.length),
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

class _RoomButton extends StatelessWidget {
  const _RoomButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = selected ? EkdColors.lightGold : EkdColors.ivory;
    return Expanded(
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: color,
          backgroundColor: danger ? EkdColors.maroon : null,
          padding: const EdgeInsets.symmetric(vertical: 6),
          minimumSize: const Size(48, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
