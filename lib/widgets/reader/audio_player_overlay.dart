// ignore: deprecated_member_use, depend_on_referenced_packages
import 'package:flutter/material.dart';
import '../../theme/theme.dart';

class AudioPlayerOverlay extends StatelessWidget {
  final String trackTitle;
  final String artworkAsset;
  final bool isCompact;
  final bool isPlaying;
  final double positionSec;
  final int totalDurationSec;
  final double playbackSpeed;
  final bool abLoopEnabled;
  final double loopStartSec;
  final double loopEndSec;
  final VoidCallback onTogglePlay;
  final ValueChanged<double> onSeek;
  final ValueChanged<double> onSpeedChanged;
  final VoidCallback onToggleAbLoop;
  final VoidCallback onSetLoopA;
  final VoidCallback onSetLoopB;
  final VoidCallback onToggleCompact;
  final VoidCallback onClose;

  const AudioPlayerOverlay({
    super.key,
    required this.trackTitle,
    required this.artworkAsset,
    required this.isCompact,
    required this.isPlaying,
    required this.positionSec,
    required this.totalDurationSec,
    required this.playbackSpeed,
    required this.abLoopEnabled,
    required this.loopStartSec,
    required this.loopEndSec,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onSpeedChanged,
    required this.onToggleAbLoop,
    required this.onSetLoopA,
    required this.onSetLoopB,
    required this.onToggleCompact,
    required this.onClose,
  });

  String _formatTime(double seconds) {
    final total = seconds.round();
    final min = total ~/ 60;
    final sec = (total % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final maxSec = totalDurationSec.toDouble().clamp(1.0, 9999.0);

    return Card(
      color: colors.surfaceContainer.withValues(alpha: AppTheme.opacityOverlay),
      elevation: AppTheme.elevationOverlay,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  child: Image.asset(
                    artworkAsset,
                    width: AppTheme.toolDialSize,
                    height: AppTheme.toolDialSize,
                    cacheWidth: 128,
                    cacheHeight: 128,
                    fit: BoxFit.cover,
                    semanticLabel: 'Visuel du morceau d’entraînement',
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trackTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '${_formatTime(positionSec)} / ${_formatTime(maxSec)} · ${playbackSpeed}x',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: appColors.subtleText,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_filled_rounded,
                    color: colors.primary,
                    size: AppTheme.iconLg,
                  ),
                  tooltip: isPlaying ? 'Pause track' : 'Play practice track',
                  onPressed: onTogglePlay,
                ),
                IconButton(
                  icon: Icon(
                    isCompact
                        ? Icons.unfold_more_rounded
                        : Icons.unfold_less_rounded,
                  ),
                  tooltip: isCompact ? 'Expand player' : 'Compact player',
                  onPressed: onToggleCompact,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close audio player',
                  onPressed: onClose,
                ),
              ],
            ),
            if (!isCompact) ...[
              Slider(
                value: positionSec.clamp(0.0, maxSec),
                min: 0.0,
                max: maxSec,
                onChanged: onSeek,
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(
                        abLoopEnabled
                            ? 'A-B ${_formatTime(loopStartSec)}–${_formatTime(loopEndSec)}'
                            : 'A-B Loop',
                      ),
                      selected: abLoopEnabled,
                      onSelected: (_) => onToggleAbLoop(),
                    ),
                    const SizedBox(width: AppTheme.spacingXs),
                    OutlinedButton(
                      onPressed: onSetLoopA,
                      child: const Text('Set A'),
                    ),
                    const SizedBox(width: AppTheme.spacingXs),
                    OutlinedButton(
                      onPressed: onSetLoopB,
                      child: const Text('Set B'),
                    ),
                    const SizedBox(width: AppTheme.spacingSm),
                    ...const [0.75, 1.0, 1.25].map((speed) {
                      return Padding(
                        padding: const EdgeInsets.only(
                          right: AppTheme.spacingXs,
                        ),
                        child: ChoiceChip(
                          label: Text('${speed}x'),
                          selected: playbackSpeed == speed,
                          onSelected: (_) => onSpeedChanged(speed),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
