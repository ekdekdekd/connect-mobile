import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ekd_connect_mobile/room/protocol.dart';

void main() {
  group('RoomWire chat', () {
    test('decodes legacy messages without reply metadata', () {
      final wire =
          RoomWire.decode(
                utf8.encode(
                  '{"v":1,"t":"chat","id":"m1","name":"A","text":"Hi","at":1}',
                ),
              )
              as ChatWire;

      expect(wire.replyTo, isNull);
    });

    test('round-trips reply metadata', () {
      final original = ChatWire(
        id: 'm2',
        name: 'B',
        text: 'Reply',
        at: 2,
        replyTo: const ChatReplyTo(id: 'm1', name: 'A', text: 'Earlier'),
      );
      final decoded = RoomWire.decode(original.encode()) as ChatWire;

      expect(decoded.replyTo?.id, 'm1');
      expect(decoded.replyTo?.name, 'A');
      expect(decoded.replyTo?.text, 'Earlier');
    });

    test('ignores malformed optional reply metadata', () {
      final wire =
          RoomWire.decode(
                utf8.encode(
                  '{"v":1,"t":"chat","id":"m1","name":"A","text":"Hi","at":1,"replyTo":{"id":3}}',
                ),
              )
              as ChatWire;

      expect(wire.text, 'Hi');
      expect(wire.replyTo, isNull);
    });
  });
}
