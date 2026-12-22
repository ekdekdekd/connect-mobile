import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// One person in the gallery: their picture or initial, name and state.
class ParticipantTile extends StatelessWidget {
  const ParticipantTile({
    super.key,
    required this.label,
    required this.muted,
    required this.cameraOff,
    required this.handUp,
    required this.videoTrack,
    required this.isScreenShare,
    required this.reaction,
    required this.isLocal,
  });

  final String label;
  final bool muted;
  final bool cameraOff;
  final bool handUp;
  final VideoTrack? videoTrack;
  final bool isScreenShare;
  final String? reaction;
  final bool isLocal;

  @override
  Widget build(BuildContext context) {
    final videoTrack = this.videoTrack;
    final reaction = this.reaction;
    return Container(
      decoration: BoxDecoration(
        color: EkdColors.roomElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: EkdColors.gold.withValues(alpha: 0.45)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if ((!cameraOff || isScreenShare) && videoTrack != null)
            VideoTrackRenderer(
              videoTrack,
              // People fill their tile; a shared screen is shown whole.
              fit: isScreenShare ? VideoViewFit.contain : VideoViewFit.cover,
            )
          else
            Center(
              child: FractionallySizedBox(
                heightFactor: 0.45,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: EkdColors.navy,
                      shape: BoxShape.circle,
                    ),
                    child: FittedBox(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          label.trim().isEmpty
                              ? '?'
                              : label.trim().characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: EkdColors.ivory,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (reaction != null)
            Positioned(
              top: 12,
              right: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Text(reaction, style: const TextStyle(fontSize: 24)),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isLocal ? '$label (you)' : label,
                      style: const TextStyle(
                        color: EkdColors.ivory,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (muted)
                    const Icon(
                      Icons.mic_off,
                      semanticLabel: 'Muted',
                      size: 14,
                      color: EkdColors.ivory,
                    ),
                  if (handUp) const Text(' ✋'),
                  if (isScreenShare)
                    const Icon(
                      Icons.screen_share,
                      semanticLabel: 'Sharing screen',
                      size: 14,
                      color: EkdColors.lightGold,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
