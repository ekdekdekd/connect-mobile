import 'dart:convert';
import 'dart:typed_data';

/// In-meeting data-channel payloads (aligned with connect-web).
sealed class RoomWire {
  const RoomWire();
  Map<String, dynamic> toJson();
  Uint8List encode() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  static RoomWire? decode(List<int> data) {
    try {
      final parsed = jsonDecode(utf8.decode(data));
      if (parsed is! Map<String, dynamic>) return null;
      if (parsed['v'] != 1) return null;
      switch (parsed['t']) {
        case 'chat':
          final replyTo = _decodeReplyTo(parsed['replyTo']);
          return ChatWire(
            id: parsed['id'] as String? ?? '',
            name: parsed['name'] as String? ?? '',
            text: parsed['text'] as String? ?? '',
            at: (parsed['at'] as num?)?.toInt() ?? 0,
            replyTo: replyTo,
          );
        case 'hand':
          return HandWire(
            id: parsed['id'] as String? ?? '',
            name: parsed['name'] as String? ?? '',
            up: parsed['up'] as bool? ?? false,
          );
        case 'react':
          return ReactWire(
            id: parsed['id'] as String? ?? '',
            name: parsed['name'] as String? ?? '',
            emoji: parsed['emoji'] as String? ?? '',
          );
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  static ChatReplyTo? _decodeReplyTo(dynamic value) {
    if (value is! Map<String, dynamic>) return null;
    final id = value['id'];
    final name = value['name'];
    final text = value['text'];
    if (id is! String || name is! String || text is! String) return null;
    return ChatReplyTo(
      id: id,
      name: name,
      text: text.length > 240 ? text.substring(0, 240) : text,
    );
  }
}

class ChatReplyTo {
  const ChatReplyTo({required this.id, required this.name, required this.text});
  final String id;
  final String name;
  final String text;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'text': text};
}

class ChatWire extends RoomWire {
  ChatWire({
    required this.id,
    required this.name,
    required this.text,
    required this.at,
    this.replyTo,
  });
  final String id;
  final String name;
  final String text;
  final int at;
  final ChatReplyTo? replyTo;

  @override
  Map<String, dynamic> toJson() => {
    'v': 1,
    't': 'chat',
    'id': id,
    'name': name,
    'text': text,
    'at': at,
    if (replyTo != null) 'replyTo': replyTo!.toJson(),
  };
}

class HandWire extends RoomWire {
  HandWire({required this.id, required this.name, required this.up});
  final String id;
  final String name;
  final bool up;

  @override
  Map<String, dynamic> toJson() => {
    'v': 1,
    't': 'hand',
    'id': id,
    'name': name,
    'up': up,
  };
}

class ReactWire extends RoomWire {
  ReactWire({required this.id, required this.name, required this.emoji});
  final String id;
  final String name;
  final String emoji;

  @override
  Map<String, dynamic> toJson() => {
    'v': 1,
    't': 'react',
    'id': id,
    'name': name,
    'emoji': emoji,
  };
}

/// Local chat row (named to avoid clash with livekit_client ChatMessage).
class MeetingChatMessage {
  MeetingChatMessage({
    required this.id,
    required this.name,
    required this.text,
    required this.at,
    this.replyTo,
  });
  final String id;
  final String name;
  final String text;
  final int at;
  final ChatReplyTo? replyTo;
}
