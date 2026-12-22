// Typed API client (MTG-370). Keep aligned with connect-web/clients/dart.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.status, this.code, this.title, [this.detail]);
  final int status;
  final String code;
  final String title;
  final String? detail;

  /// User-facing join/auth messages (avoid raw detail keys like "check the invitation").
  String get userMessage {
    switch (code) {
      case 'EKDC-MEET-002':
        return 'Enter a display name.';
      case 'EKDC-MEET-003':
        return 'Meeting not found. Check the meeting ID or link.';
      case 'EKDC-MEET-019':
        return 'Incorrect passcode. Enter the passcode from the invitation, or ask the host.';
      case 'EKDC-MEET-020':
        return 'This meeting is locked. Ask the host to unlock it.';
      case 'EKDC-MEET-021':
        return 'Sign in is required to join this meeting.';
      case 'EKDC-MEDIA-001':
        return 'Could not prepare media. You can still enter the lobby or room.';
      default:
        if (detail != null &&
            detail!.isNotEmpty &&
            detail!.toLowerCase() != 'check the invitation') {
          return detail!;
        }
        return title.isNotEmpty ? title : toString();
    }
  }

  @override
  String toString() => 'ApiException($status $code: ${detail ?? title})';
}

class Meeting {
  Meeting({
    required this.id,
    required this.title,
    required this.status,
    required this.joinUrl,
    required this.lobbyEnabled,
  });
  final String id;
  final String title;
  final String status;
  final String joinUrl;
  final bool lobbyEnabled;

  factory Meeting.fromJson(Map<String, dynamic> j) => Meeting(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    status: j['status'] as String? ?? '',
    joinUrl: j['join_url'] as String? ?? '',
    lobbyEnabled: j['lobby_enabled'] as bool? ?? true,
  );
}

class MediaInfo {
  MediaInfo({required this.provider, required this.url, required this.mode});
  final String provider;
  final String url;
  final String mode;

  factory MediaInfo.fromJson(Map<String, dynamic>? j) => MediaInfo(
    provider: j?['provider'] as String? ?? 'livekit',
    url: j?['url'] as String? ?? '',
    mode: j?['mode'] as String? ?? 'placeholder',
  );
}

class JoinResponse {
  JoinResponse({
    required this.state,
    required this.participantId,
    required this.meeting,
    this.roomToken,
    required this.media,
    this.isHost = false,
  });
  final String state;
  final String participantId;
  final Meeting meeting;
  final String? roomToken;
  final MediaInfo media;
  final bool isHost;

  factory JoinResponse.fromJson(Map<String, dynamic> j) => JoinResponse(
    state: j['state'] as String,
    participantId: j['participant_id'] as String,
    meeting: Meeting.fromJson(j['meeting'] as Map<String, dynamic>),
    roomToken: j['room_token'] as String?,
    media: MediaInfo.fromJson(j['media'] as Map<String, dynamic>?),
    isHost: j['is_host'] == true,
  );
}

class JoinContext {
  JoinContext({
    required this.meetingId,
    required this.displayName,
    this.participantId = '',
    this.passcode,
    this.roomToken,
    this.mediaMode,
    this.mediaUrl,
    this.isHost = false,
    this.cameraOn = false,
    this.microphoneOn = false,
  });
  String meetingId;
  String displayName;
  String participantId;
  String? passcode;
  String? roomToken;
  String? mediaMode;
  String? mediaUrl;
  bool isHost;
  bool cameraOn;
  bool microphoneOn;
}

class PersonalRoomSettings {
  const PersonalRoomSettings({
    required this.meetingId,
    required this.meetingIdDisplay,
    required this.title,
    required this.passcode,
    required this.inviteLink,
    required this.lobbyEnabled,
    required this.requireAuth,
    required this.videoHostOn,
    required this.videoParticipantOn,
    required this.chatAccess,
  });

  final String meetingId;
  final String meetingIdDisplay;
  final String title;
  final String passcode;
  final String inviteLink;
  final bool lobbyEnabled;
  final bool requireAuth;
  final bool videoHostOn;
  final bool videoParticipantOn;
  final bool chatAccess;

  factory PersonalRoomSettings.fromJson(Map<String, dynamic> json) {
    final meeting = json['meeting'];
    if (meeting is! Map<String, dynamic>) {
      throw const FormatException(
        'Personal room response did not include a meeting.',
      );
    }
    return PersonalRoomSettings(
      meetingId: meeting['id'] as String? ?? '',
      meetingIdDisplay: json['meeting_id_display'] as String? ?? '',
      title: meeting['title'] as String? ?? '',
      passcode: json['passcode'] as String? ?? '',
      inviteLink: json['invite_link'] as String? ?? '',
      lobbyEnabled: meeting['lobby_enabled'] as bool? ?? true,
      requireAuth: meeting['require_auth'] as bool? ?? false,
      videoHostOn: meeting['video_host_on'] as bool? ?? true,
      videoParticipantOn: meeting['video_participant_on'] as bool? ?? true,
      chatAccess: meeting['chat_access'] as bool? ?? true,
    );
  }
}

/// Keeps the camera picture small to save data. Lasts until the app closes.
bool lowDataMode = false;

/// Process-wide join context for the IA flow (no secure storage yet).
JoinContext? activeJoin;
String? accessToken;

class EkdConnectClient {
  /// Debug → localhost. Release → production API unless [baseUrl] is passed.
  EkdConnectClient({String? baseUrl})
    : baseUrl =
          baseUrl ??
          (kReleaseMode
              ? 'https://connect.ekddigital.com/v1'
              : 'http://127.0.0.1:8080/v1');
  final String baseUrl;

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final h = <String, String>{
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };
    if (accessToken != null && accessToken!.isNotEmpty) {
      h['Authorization'] = 'Bearer $accessToken';
    }
    late http.Response res;
    final encoded = body == null ? null : jsonEncode(body);
    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: h);
      case 'POST':
        res = await http.post(uri, headers: h, body: encoded);
      case 'PATCH':
        res = await http.patch(uri, headers: h, body: encoded);
      case 'DELETE':
        res = await http.delete(uri, headers: h);
      default:
        throw ArgumentError(method);
    }
    if (res.statusCode == 204) return null;
    final data = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 400) {
      final m = data is Map<String, dynamic> ? data : <String, dynamic>{};
      throw ApiException(
        res.statusCode,
        m['code'] as String? ?? 'EKDC-HTTP',
        m['title'] as String? ?? res.reasonPhrase ?? 'Error',
        m['detail'] as String?,
      );
    }
    return data as Map<String, dynamic>?;
  }

  Future<void> createSession(String email, String password) async {
    final data = await _request(
      'POST',
      '/sessions',
      body: {'email': email, 'password': password},
    );
    accessToken = data!['access_token'] as String?;
  }

  Future<void> deleteSession() async {
    try {
      await _request('DELETE', '/sessions/me');
    } finally {
      accessToken = null;
    }
  }

  Future<List<Meeting>> listMeetings() async {
    final data = await _request('GET', '/meetings');
    final items = (data!['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    return items.map(Meeting.fromJson).toList();
  }

  Future<Meeting> createMeeting(
    String title, {
    bool lobbyEnabled = true,
    String? passcode,
    bool usePmi = false,
    String meetingIdMode = 'generate',
    DateTime? startsAt,
  }) async {
    final pmi = usePmi || meetingIdMode == 'pmi';
    final body = <String, dynamic>{
      'title': title,
      'kind': startsAt == null ? 'instant' : 'scheduled',
      if (startsAt != null) 'starts_at': startsAt.toUtc().toIso8601String(),
      'lobby_enabled': lobbyEnabled,
      'meeting_id_mode': pmi ? 'pmi' : 'generate',
      'use_pmi': pmi,
    };
    if (passcode != null && passcode.isNotEmpty) {
      body['passcode'] = passcode;
    }
    final data = await _request(
      'POST',
      '/meetings',
      body: body,
      headers: {
        'Idempotency-Key': DateTime.now().microsecondsSinceEpoch.toString(),
      },
    );
    return Meeting.fromJson(data!);
  }

  Future<JoinResponse> joinMeeting(
    String meetingId,
    String displayName, {
    String? passcode,
  }) async {
    final data = await _request(
      'POST',
      '/meetings/${Uri.encodeComponent(meetingId)}/join',
      body: {
        'display_name': displayName,
        if (passcode != null) 'passcode': passcode,
      },
    );
    return JoinResponse.fromJson(data!);
  }

  Future<Map<String, dynamic>> lobbyStatus(
    String meetingId,
    String participantId,
  ) async {
    final q = Uri.encodeQueryComponent(participantId);
    final data = await _request(
      'GET',
      '/meetings/${Uri.encodeComponent(meetingId)}/lobby?participant_id=$q',
    );
    return data!;
  }

  Future<void> admitLobby(String meetingId) async {
    await _request(
      'POST',
      '/meetings/${Uri.encodeComponent(meetingId)}/lobby/admit',
    );
  }

  Future<PersonalRoomSettings> getPersonalRoom() async {
    final data = await _request('GET', '/me/personal-room');
    return PersonalRoomSettings.fromJson(data!);
  }

  Future<PersonalRoomSettings> updatePersonalRoom({
    String? title,
    String? passcode,
    bool? lobbyEnabled,
    bool? requireAuth,
    bool? videoHostOn,
    bool? videoParticipantOn,
    bool? chatAccess,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (passcode != null) body['passcode'] = passcode;
    if (lobbyEnabled != null) body['lobby_enabled'] = lobbyEnabled;
    if (requireAuth != null) body['require_auth'] = requireAuth;
    if (videoHostOn != null) body['video_host_on'] = videoHostOn;
    if (videoParticipantOn != null) {
      body['video_participant_on'] = videoParticipantOn;
    }
    if (chatAccess != null) body['chat_access'] = chatAccess;
    final data = await _request('PATCH', '/me/personal-room', body: body);
    return PersonalRoomSettings.fromJson(data!);
  }

  Future<Map<String, dynamic>> claimHost(
    String meetingId,
    String hostKey,
  ) async {
    final data = await _request(
      'POST',
      '/meetings/${Uri.encodeComponent(meetingId)}/claim-host',
      body: {'host_key': hostKey},
    );
    return data!;
  }
}

final api = EkdConnectClient();

String parseMeetingId(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.hasScheme) {
    final q = uri.queryParameters['meeting'];
    if (q != null && q.isNotEmpty) return q;
    final segs = uri.pathSegments;
    for (var i = 0; i < segs.length; i++) {
      if ((segs[i] == 'j' || segs[i] == 'join') && i + 1 < segs.length) {
        return segs[i + 1];
      }
    }
    if (segs.isNotEmpty) return segs.last;
  }
  final digits = trimmed.replaceAll(RegExp(r'\s+'), '');
  if (RegExp(r'^\d{9,11}$').hasMatch(digits)) return digits;
  final match = RegExp(r'mtg_[\w-]+', caseSensitive: false).firstMatch(trimmed);
  return match?.group(0) ?? digits;
}

String parsePasscodeFromLink(String input) {
  final uri = Uri.tryParse(input.trim());
  if (uri == null || !uri.hasScheme) return '';
  return uri.queryParameters['pwd'] ?? '';
}
