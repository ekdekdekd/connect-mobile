import 'dart:async';

import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'theme.dart';

/// Shows this device's camera before joining, only while [on].
class DevicePreview extends StatefulWidget {
  const DevicePreview({super.key, required this.on});

  final bool on;

  @override
  State<DevicePreview> createState() => _DevicePreviewState();
}

class _DevicePreviewState extends State<DevicePreview> {
  LocalVideoTrack? _track;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.on) unawaited(_start());
  }

  @override
  void didUpdateWidget(DevicePreview old) {
    super.didUpdateWidget(old);
    if (widget.on == old.on) return;
    if (widget.on) {
      unawaited(_start());
    } else {
      _stop();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _failed = false);
    try {
      final track = await LocalVideoTrack.createCameraTrack();
      if (!mounted || !widget.on || _track != null) {
        await track.stop();
        return;
      }
      setState(() => _track = track);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _stop() {
    final track = _track;
    _track = null;
    if (track != null) unawaited(track.stop());
  }

  @override
  Widget build(BuildContext context) {
    final track = _track;
    final l10n = localeController.l10n;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: EkdColors.roomElevated,
          child: widget.on && track != null
              ? VideoTrackRenderer(track, fit: VideoViewFit.cover)
              : Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      l10n.t(
                        _failed && widget.on
                            ? 'prejoin.noCamera'
                            : 'prejoin.cameraOff',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: EkdColors.ivory),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
