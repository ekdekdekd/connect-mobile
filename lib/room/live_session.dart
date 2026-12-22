import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter_background/flutter_background.dart';
import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

import '../api_client.dart';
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
  bool sharing = false;
  bool live = false;
  bool mediaPending = false;
  String status = 'Connecting…';
  String? mediaActionError;
  final List<MeetingChatMessage> chatMessages = [];
  final Map<String, bool> remoteMuted = {};
  final Map<String, bool> remoteCamOff = {};
  final Map<String, bool> hands = {};
  final Map<String, String> reactions = {};
  final Map<String, Timer> _reactionTimers = {};
  Future<bool>? _backgroundDisable;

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
    if (mediaMode != 'live' ||
        mediaUrl == null ||
        mediaUrl.isEmpty ||
        roomToken == null) {
      mediaPending = true;
      status =
          'Media connects when the self-hosted LiveKit server is configured.';
      notifyListeners();
      return;
    }

    final room = Room(
      roomOptions: RoomOptions(
        // Only fetch and send picture sizes that someone is looking at.
        adaptiveStream: true,
        dynacast: true,
        defaultCameraCaptureOptions: CameraCaptureOptions(
          params: lowDataMode
              ? VideoParametersPresets.h180_169
              : VideoParametersPresets.h720_169,
        ),
      ),
    );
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
        reactions.remove(e.participant.identity);
        _reactionTimers.remove(e.participant.identity)?.cancel();
        notifyListeners();
      })
      ..on<LocalTrackUnpublishedEvent>((e) {
        if (e.publication.source == TrackSource.screenShareVideo) {
          sharing = false;
          unawaited(_disableScreenShareBackground());
          notifyListeners();
        }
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
          chatMessages.add(
            MeetingChatMessage(
              id: wire.id,
              name: wire.name,
              text: wire.text,
              at: wire.at,
              replyTo: wire.replyTo,
            ),
          );
          notifyListeners();
        } else if (wire is HandWire) {
          hands[wire.id] = wire.up;
          if (wire.id == participantId || wire.id == 'local') {
            handUp = wire.up;
          }
          notifyListeners();
        } else if (wire is ReactWire) {
          _showReaction(wire.id, wire.emoji);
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

  Future<void> toggleScreenShare() async {
    if (!Platform.isAndroid) {
      throw UnsupportedError(
        'Screen sharing is not configured for this iOS build. '
        'It requires a ReplayKit broadcast extension and App Group signing.',
      );
    }
    final room = _room;
    final participant = room?.localParticipant;
    if (!live || participant == null) {
      throw StateError('Connect to the meeting before sharing your screen.');
    }

    mediaActionError = null;
    if (sharing) {
      try {
        await participant.setScreenShareEnabled(false);
      } finally {
        sharing = false;
        await _disableScreenShareBackground();
        notifyListeners();
      }
      return;
    }

    final permissionGranted = await Hardware.instance
        // ignore: experimental_member_use
        .requestCapturePermission();
    if (!permissionGranted) {
      throw StateError('Screen capture permission was not granted.');
    }
    final initialized = await FlutterBackground.initialize(
      androidConfig: const FlutterBackgroundAndroidConfig(
        notificationTitle: 'EKD Connect screen sharing',
        notificationText: 'Your screen is being shared in a meeting.',
        notificationIcon: AndroidResource(
          name: 'ic_launcher',
          defType: 'mipmap',
        ),
        shouldRequestBatteryOptimizationsOff: false,
        enableWifiLock: false,
      ),
    );
    if (!initialized) {
      throw StateError('Could not initialize screen sharing background mode.');
    }
    final backgroundEnabled =
        await FlutterBackground.enableBackgroundExecution();
    if (!backgroundEnabled) {
      await _disableScreenShareBackground();
      throw StateError(
        'Could not keep screen sharing active in the background.',
      );
    }
    try {
      final publication = await participant.setScreenShareEnabled(true);
      if (publication == null) {
        throw StateError('The screen share track was not published.');
      }
      sharing = true;
      notifyListeners();
    } catch (_) {
      await _disableScreenShareBackground();
      rethrow;
    }
  }

  Future<void> _disableScreenShareBackground() async {
    if (!FlutterBackground.isBackgroundExecutionEnabled) return;
    final pending = _backgroundDisable;
    if (pending != null) {
      await pending;
      return;
    }
    try {
      final future = FlutterBackground.disableBackgroundExecution();
      _backgroundDisable = future;
      final disabled = await future;
      if (!disabled) {
        mediaActionError = 'Could not stop screen sharing background mode.';
        notifyListeners();
      }
    } on Exception catch (error) {
      mediaActionError =
          'Could not stop screen sharing background mode: $error';
      notifyListeners();
    } finally {
      _backgroundDisable = null;
    }
  }

  Future<void> sendReaction(String emoji) async {
    final id = _room?.localParticipant?.identity;
    final reactionId = id?.isNotEmpty == true
        ? id!
        : participantId.isNotEmpty
        ? participantId
        : 'local';
    _showReaction(reactionId, emoji);
    await _publish(ReactWire(id: reactionId, name: displayName, emoji: emoji));
  }

  void _showReaction(String id, String emoji) {
    _reactionTimers.remove(id)?.cancel();
    reactions[id] = emoji;
    _reactionTimers[id] = Timer(const Duration(seconds: 3), () {
      reactions.remove(id);
      _reactionTimers.remove(id);
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> sendChat(String text, {ChatReplyTo? replyTo}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final msg = MeetingChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: displayName,
      text: trimmed,
      at: DateTime.now().millisecondsSinceEpoch,
      replyTo: replyTo,
    );
    chatMessages.add(msg);
    await _publish(
      ChatWire(
        id: msg.id,
        name: msg.name,
        text: msg.text,
        at: msg.at,
        replyTo: msg.replyTo,
      ),
    );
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
      await _room!.localParticipant?.publishData(wire.encode(), reliable: true);
    } catch (_) {
      /* local-only until media live */
    }
  }

  Future<void> disconnect() async {
    for (final timer in _reactionTimers.values) {
      timer.cancel();
    }
    _reactionTimers.clear();
    reactions.clear();
    if (sharing) {
      try {
        await _room?.localParticipant?.setScreenShareEnabled(false);
      } on Exception catch (error) {
        mediaActionError = 'Could not stop screen sharing: $error';
      } finally {
        sharing = false;
      }
    }
    await _disableScreenShareBackground();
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
