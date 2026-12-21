import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

import 'media_diagnostics.dart';
import 'protocol.dart';

/// LiveKit OSS session for mobile (self-hosted SFU only via API-minted JWT).
class LiveSession extends ChangeNotifier {
  LiveSession({
    required this.displayName,
    required this.participantId,
    this.preferMuted = true,
    this.preferCameraOff = true,
  });

  final String displayName;
  final String participantId;
  final bool preferMuted;
  final bool preferCameraOff;

  Room? _room;
  EventsListener<RoomEvent>? _listener;
  bool muted = true;
  bool cameraOff = true;
  bool handUp = false;
  bool live = false;
  bool mediaPending = false;
  String status = 'Connecting…';
  final List<MeetingChatMessage> chatMessages = [];
  final Map<String, bool> remoteMuted = {};
  final Map<String, bool> remoteCamOff = {};
  final Map<String, bool> hands = {};

  Room? get room => _room;
  List<RemoteParticipant> get remotes =>
      _room?.remoteParticipants.values.toList() ?? const [];

  Future<void> connect({
    required String? mediaMode,
    required String? mediaUrl,
    required String? roomToken,
  }) async {
    muted = preferMuted;
    cameraOff = preferCameraOff;
    if (mediaMode != 'live' || mediaUrl == null || mediaUrl.isEmpty || roomToken == null) {
      mediaPending = true;
      status = 'Media connects when the self-hosted LiveKit server is configured.';
      notifyListeners();
      return;
    }

    final room = Room();
    _room = room;
    _listener = room.createListener();
    _listener!
      ..on<RoomConnectedEvent>((_) {
        status = 'Connected';
        notifyListeners();
      })
      ..on<RoomDisconnectedEvent>((_) {
        live = false;
        status = 'Disconnected';
        notifyListeners();
      })
      ..on<ParticipantConnectedEvent>((_) => notifyListeners())
      ..on<ParticipantDisconnectedEvent>((e) {
        remoteMuted.remove(e.participant.identity);
        remoteCamOff.remove(e.participant.identity);
        hands.remove(e.participant.identity);
        notifyListeners();
      })
      ..on<TrackSubscribedEvent>((e) {
        if (e.track.kind == TrackType.AUDIO) {
          remoteMuted[e.participant.identity] = false;
        }
        if (e.track.kind == TrackType.VIDEO) {
          remoteCamOff[e.participant.identity] = false;
        }
        notifyListeners();
      })
      ..on<TrackUnsubscribedEvent>((e) {
        if (e.track.kind == TrackType.AUDIO) {
          remoteMuted[e.participant.identity] = true;
        }
        if (e.track.kind == TrackType.VIDEO) {
          remoteCamOff[e.participant.identity] = true;
        }
        notifyListeners();
      })
      ..on<TrackMutedEvent>((e) {
        if (e.participant is LocalParticipant) return;
        if (e.publication.kind == TrackType.AUDIO) {
          remoteMuted[e.participant.identity] = true;
        }
        if (e.publication.kind == TrackType.VIDEO) {
          remoteCamOff[e.participant.identity] = true;
        }
        notifyListeners();
      })
      ..on<TrackUnmutedEvent>((e) {
        if (e.participant is LocalParticipant) return;
        if (e.publication.kind == TrackType.AUDIO) {
          remoteMuted[e.participant.identity] = false;
        }
        if (e.publication.kind == TrackType.VIDEO) {
          remoteCamOff[e.participant.identity] = false;
        }
        notifyListeners();
      })
      ..on<DataReceivedEvent>((e) {
        final wire = RoomWire.decode(e.data);
        if (wire is ChatWire) {
          chatMessages.add(MeetingChatMessage(
            id: wire.id,
            name: wire.name,
            text: wire.text,
            at: wire.at,
          ));
          notifyListeners();
        } else if (wire is HandWire) {
          hands[wire.id] = wire.up;
          if (wire.id == participantId || wire.id == 'local') {
            handUp = wire.up;
          }
          notifyListeners();
        }
      });

    try {
      await room.connect(mediaUrl, roomToken);
      await room.localParticipant?.setMicrophoneEnabled(!preferMuted);
      await room.localParticipant?.setCameraEnabled(!preferCameraOff);
      live = true;
      mediaPending = false;
      status = 'Connected';
      notifyListeners();
    } catch (e) {
      live = false;
      mediaPending = true;
      status = 'Could not connect media. Check LIVEKIT_* / self-hosted SFU.';
      notifyListeners();
    }
  }

  Future<void> toggleMute() async {
    muted = !muted;
    await _room?.localParticipant?.setMicrophoneEnabled(!muted);
    notifyListeners();
  }

  Future<void> toggleCamera() async {
    cameraOff = !cameraOff;
    await _room?.localParticipant?.setCameraEnabled(!cameraOff);
    notifyListeners();
  }

  Future<void> toggleHand() async {
    handUp = !handUp;
    final id = participantId.isEmpty ? 'local' : participantId;
    hands[id] = handUp;
    await _publish(HandWire(id: id, name: displayName, up: handUp));
    notifyListeners();
  }

  Future<void> sendChat(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final msg = MeetingChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: displayName,
      text: trimmed,
      at: DateTime.now().millisecondsSinceEpoch,
    );
    chatMessages.add(msg);
    await _publish(ChatWire(
      id: msg.id,
      name: msg.name,
      text: msg.text,
      at: msg.at,
    ));
    notifyListeners();
  }

  Future<String> createMediaDiagnosticsJson() async {
    final tracks = <MediaTrackDiagnostic>[];
    final room = _room;
    final local = room?.localParticipant;

    for (final publication in local?.audioTrackPublications ?? const []) {
      final track = publication.track;
      if (track == null) continue;
      final stats = await track.getSenderStats();
      if (stats == null) continue;
      tracks.add(
        MediaTrackDiagnostic(
          direction: 'outbound',
          kind: 'audio',
          codec: stats.mimeType,
          bytes: stats.bytesSent?.toInt() ?? 0,
          packets: stats.packetsSent?.toInt(),
          packetsLost: stats.packetsLost?.toInt(),
          jitterMs: stats.jitter == null
              ? null
              : (stats.jitter! * 1000).round(),
        ),
      );
    }

    for (final publication in local?.videoTrackPublications ?? const []) {
      final track = publication.track;
      if (track == null) continue;
      final stats = await track.getSenderStats();
      for (final stat in stats) {
        tracks.add(
          MediaTrackDiagnostic(
            direction: 'outbound',
            kind: 'video',
            codec: stat.mimeType,
            bytes: stat.bytesSent?.toInt() ?? 0,
            packets: stat.packetsSent?.toInt(),
            packetsLost: stat.packetsLost?.toInt(),
            jitterMs: stat.jitter == null
                ? null
                : (stat.jitter! * 1000).round(),
            frames: stat.framesSent?.toInt(),
            width: stat.frameWidth?.toInt(),
            height: stat.frameHeight?.toInt(),
            framesPerSecond: stat.framesPerSecond?.toInt(),
          ),
        );
      }
    }

    if (room != null) {
      for (final participant in room.remoteParticipants.values) {
        for (final publication in participant.audioTrackPublications) {
          final track = publication.track;
          if (track == null) continue;
          final stats = await track.getReceiverStats();
          if (stats == null) continue;
          tracks.add(
            MediaTrackDiagnostic(
              direction: 'inbound',
              kind: 'audio',
              codec: stats.mimeType,
              bytes: stats.bytesReceived?.toInt() ?? 0,
              packets: stats.packetsReceived?.toInt(),
              packetsLost: stats.packetsLost?.toInt(),
              jitterMs: stats.jitter == null
                  ? null
                  : (stats.jitter! * 1000).round(),
            ),
          );
        }

        for (final publication in participant.videoTrackPublications) {
          final track = publication.track;
          if (track == null) continue;
          final stats = await track.getReceiverStats();
          if (stats == null) continue;
          tracks.add(
            MediaTrackDiagnostic(
              direction: 'inbound',
              kind: 'video',
              codec: stats.mimeType,
              bytes: stats.bytesReceived?.toInt() ?? 0,
              packets: stats.packetsReceived?.toInt(),
              packetsLost: stats.packetsLost?.toInt(),
              jitterMs: stats.jitter == null
                  ? null
                  : (stats.jitter! * 1000).round(),
              frames: stats.framesDecoded?.toInt(),
              framesDropped: stats.framesDropped?.toInt(),
              width: stats.frameWidth?.toInt(),
              height: stats.frameHeight?.toInt(),
              framesPerSecond: stats.framesPerSecond?.toInt(),
            ),
          );
        }
      }
    }

    final snapshot = createMediaDiagnosticsSnapshot(
      platform: Platform.operatingSystem,
      connectionState: room?.connectionState.name ?? 'disconnected',
      participantCount: room == null ? 0 : room.remoteParticipants.length + 1,
      tracks: tracks,
    );
    return const JsonEncoder.withIndent('  ').convert(snapshot);
  }

  Future<void> _publish(RoomWire wire) async {
    if (!live || _room == null) return;
    try {
      await _room!.localParticipant?.publishData(
        wire.encode(),
        reliable: true,
      );
    } catch (_) {
      /* local-only until media live */
    }
  }

  Future<void> disconnect() async {
    await _listener?.cancelAll();
    await _listener?.dispose();
    _listener = null;
    await _room?.disconnect();
    await _room?.dispose();
    _room = null;
    live = false;
  }

  @override
  void dispose() {
    unawaited(disconnect());
    super.dispose();
  }
}
