import 'dart:convert';

import 'package:ekd_connect_mobile/room/media_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('createMediaDiagnosticsSnapshot', () {
    test(
      'summarizes traffic and omits track identifiers and network addresses',
      () {
        final snapshot = createMediaDiagnosticsSnapshot(
          platform: 'android',
          connectionState: 'connected',
          participantCount: 2,
          capturedAt: DateTime.utc(2026, 1, 1),
          tracks: const [
            MediaTrackDiagnostic(
              direction: 'outbound',
              kind: 'audio',
              codec: 'audio/opus',
              bytes: 2048,
              packets: 20,
              packetsLost: 1,
            ),
            MediaTrackDiagnostic(
              direction: 'inbound',
              kind: 'video',
              codec: 'video/VP8',
              bytes: 4096,
              packets: 40,
              packetsLost: 2,
              jitterMs: 25,
              frames: 18,
              framesDropped: 1,
              width: 640,
              height: 480,
              framesPerSecond: 15,
            ),
          ],
        );

        expect(snapshot['connectionState'], 'connected');
        expect(snapshot['participantCount'], 2);
        expect(snapshot['runtime'], containsPair('platform', 'android'));
        expect(snapshot['counterScope'], contains('Cumulative'));
        expect(snapshot['iceRoute'], {
          'available': false,
          'reason':
              'The public LiveKit Flutter track-stats API does not expose the selected ICE route.',
        });
        expect(snapshot['totals'], {
          'bytesSent': 2048,
          'bytesReceived': 4096,
          'packetsLost': 3,
        });
        expect((snapshot['tracks'] as List).last, containsPair('jitterMs', 25));
        expect(
          (snapshot['tracks'] as List).last,
          containsPair('framesDropped', 1),
        );

        final json = jsonEncode(snapshot);
        expect(json, isNot(contains('192.0.2.')));
        expect(json, isNot(contains('streamId')));
        expect(json, isNot(contains('participantIdentity')));
      },
    );

    test('reports zero totals when no track statistics are available', () {
      final snapshot = createMediaDiagnosticsSnapshot(
        platform: 'ios',
        connectionState: 'disconnected',
        participantCount: 0,
        tracks: const [],
      );

      expect(snapshot['totals'], {
        'bytesSent': 0,
        'bytesReceived': 0,
        'packetsLost': 0,
      });
      expect(snapshot['tracks'], isEmpty);
      expect(snapshot['iceRoute'], containsPair('available', false));
    });
  });
}
