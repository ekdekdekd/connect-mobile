import 'package:flutter_test/flutter_test.dart';
import 'package:ekd_connect_mobile/api_client.dart';

void main() {
  test('reads supported Personal Room settings from API response', () {
    final settings = PersonalRoomSettings.fromJson({
      'meeting_id_display': '123 456 789',
      'passcode': 'secret',
      'invite_link': 'https://connect.example/join/123456789',
      'meeting': {
        'id': '123456789',
        'title': 'My room',
        'lobby_enabled': false,
        'require_auth': true,
        'video_host_on': false,
        'video_participant_on': true,
        'chat_access': false,
      },
    });

    expect(settings.meetingId, '123456789');
    expect(settings.meetingIdDisplay, '123 456 789');
    expect(settings.title, 'My room');
    expect(settings.passcode, 'secret');
    expect(settings.inviteLink, 'https://connect.example/join/123456789');
    expect(settings.lobbyEnabled, isFalse);
    expect(settings.requireAuth, isTrue);
    expect(settings.videoHostOn, isFalse);
    expect(settings.videoParticipantOn, isTrue);
    expect(settings.chatAccess, isFalse);
  });
}
