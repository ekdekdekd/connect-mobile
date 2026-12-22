import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'live_session.dart';
import 'protocol.dart';

/// The meeting chat: messages, replies and the message box.
class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key, required this.session});

  final LiveSession? session;

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final chatCtrl = TextEditingController();
  MeetingChatMessage? replyTo;

  @override
  void dispose() {
    chatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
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
    widget.session?.sendChat(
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
}
