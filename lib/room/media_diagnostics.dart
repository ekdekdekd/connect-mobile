class MediaTrackDiagnostic {
  const MediaTrackDiagnostic({
    required this.direction,
    required this.kind,
    required this.bytes,
    this.codec,
    this.packets,
    this.packetsLost,
    this.jitterMs,
    this.frames,
    this.framesDropped,
    this.width,
    this.height,
    this.framesPerSecond,
  });

  final String direction;
  final String kind;
  final int bytes;
  final String? codec;
  final int? packets;
  final int? packetsLost;
  final int? jitterMs;
  final int? frames;
  final int? framesDropped;
  final int? width;
  final int? height;
  final int? framesPerSecond;

  Map<String, Object?> toJson() => {
    'direction': direction,
    'kind': kind,
    'codec': codec,
    'bytes': bytes,
    'packets': packets,
    'packetsLost': packetsLost,
    'jitterMs': jitterMs,
    'frames': frames,
    'framesDropped': framesDropped,
    'width': width,
    'height': height,
    'framesPerSecond': framesPerSecond,
  }..removeWhere((_, value) => value == null);
}

Map<String, Object?> createMediaDiagnosticsSnapshot({
  required String platform,
  required String connectionState,
  required int participantCount,
  required Iterable<MediaTrackDiagnostic> tracks,
  DateTime? capturedAt,
}) {
  final trackList = tracks.toList(growable: false);
  final bytesSent = trackList
      .where((track) => track.direction == 'outbound')
      .fold<int>(0, (total, track) => total + track.bytes);
  final bytesReceived = trackList
      .where((track) => track.direction == 'inbound')
      .fold<int>(0, (total, track) => total + track.bytes);
  final packetsLost = trackList.fold<int>(
    0,
    (total, track) => total + (track.packetsLost ?? 0),
  );

  return {
    'schemaVersion': 1,
    'capturedAt': (capturedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'runtime': {'platform': platform},
    'connectionState': connectionState,
    'participantCount': participantCount,
    'counterScope':
        'Cumulative per active WebRTC track; counters can reset after reconnect or track replacement.',
    'iceRoute': {
      'available': false,
      'reason':
          'The public LiveKit Flutter track-stats API does not expose the selected ICE route.',
    },
    'totals': {
      'bytesSent': bytesSent,
      'bytesReceived': bytesReceived,
      'packetsLost': packetsLost,
    },
    'tracks': trackList.map((track) => track.toJson()).toList(growable: false),
  };
}
