// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class MetronomeOverlay extends StatelessWidget {
  final bool isRunning;
  final int bpm;
  final int beatsPerBar;
  final int currentBeat;
  final MetronomeDisplayMode mode;
  final bool isMuted;
  final String? soundError;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onBpmChanged;
  final ValueChanged<int> onBeatsPerBarChanged;
  final ValueChanged<MetronomeDisplayMode> onModeChanged;
  final VoidCallback onTapTempo;
  final VoidCallback onToggleMute;
  final VoidCallback onClose;
  final VoidCallback onRetrySound;

  const MetronomeOverlay({
    super.key,
    required this.isRunning,
    required this.bpm,
    required this.beatsPerBar,
    required this.currentBeat,
    required this.mode,
    required this.isMuted,
    required this.soundError,
    required this.onTogglePlay,
    required this.onBpmChanged,
    required this.onBeatsPerBarChanged,
    required this.onModeChanged,
    required this.onTapTempo,
    required this.onToggleMute,
    required this.onClose,
    required this.onRetrySound,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppTheme.metronomePanelMaxWidth,
      ),
      child: Card(
        color: colors.surfaceContainer.withValues(alpha: AppTheme.opacityOverlay),
        elevation: AppTheme.elevationOverlay,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingMd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.av_timer_rounded, color: colors.primary),
                  const SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Métronome de scène',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                    ),
                    tooltip: isMuted ? 'Clic pour réactiver le son' : 'Clic pour désactiver le son',
                    onPressed: onToggleMute,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Ferme le métronome',
                    onPressed: onClose,
                  ),
                ],
              ),
              if (soundError != null) ...[
                const SizedBox(height: AppTheme.spacingXs),
                InkWell(
                  onTap: onRetrySound,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    ),
                    child: Text(
                      'Son off: $soundError (Appuyez pour réessayer)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTheme.spacingSm),
              // Display Mode selector
              SegmentedButton<MetronomeDisplayMode>(
                segments: const [
                  ButtonSegment(
                    value: MetronomeDisplayMode.pendulum,
                    label: Text('Pendule'),
                  ),
                  ButtonSegment(
                    value: MetronomeDisplayMode.beatDots,
                    label: Text('Points'),
                  ),
                  ButtonSegment(
                    value: MetronomeDisplayMode.screenFlash,
                    label: Text('Flash'),
                  ),
                ],
                selected: {mode},
                onSelectionChanged: (v) => onModeChanged(v.first),
              ),
              const SizedBox(height: AppTheme.spacingMd),
              if (mode == MetronomeDisplayMode.pendulum)
                AnimatedAlign(
                  duration: Duration(
                    milliseconds: (60000 ~/ bpm.clamp(30, 300) * 0.7).round(),
                  ),
                  curve: Curves.easeInOut,
                  alignment: !isRunning
                      ? Alignment.center
                      : (currentBeat.isEven
                          ? Alignment.centerLeft
                          : Alignment.centerRight),
                  child: Container(
                    width: AppTheme.iconMd,
                    height: AppTheme.iconMd,
                    decoration: BoxDecoration(
                      color: isRunning && currentBeat == 0
                          ? colors.primary
                          : colors.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(beatsPerBar, (i) {
                    final active = isRunning && currentBeat == i;
                    final isAccent = i == 0;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 90),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingXs,
                      ),
                      width: active
                          ? AppTheme.beatDotActiveSize
                          : AppTheme.beatDotSize,
                      height: active
                          ? AppTheme.beatDotActiveSize
                          : AppTheme.beatDotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active
                            ? (isAccent ? colors.primary : appColors.success)
                            : colors.surfaceContainerHighest,
                      ),
                    );
                  }),
                ),
              const SizedBox(height: AppTheme.spacingMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: () => onBpmChanged(bpm - 1),
                    tooltip: 'Diminue les BPM',
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  Column(
                    children: [
                      Text('$bpm', style: theme.textTheme.headlineLarge),
                      Text('BPM', style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(width: AppTheme.spacingMd),
                  IconButton.filledTonal(
                    onPressed: () => onBpmChanged(bpm + 1),
                    tooltip: 'Augmente les BPM',
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              Slider(
                value: bpm.toDouble(),
                min: 30,
                max: 240,
                onChanged: (v) => onBpmChanged(v.round()),
              ),
              Wrap(
                spacing: AppTheme.spacingXs,
                runSpacing: AppTheme.spacingXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ...const [2, 3, 4, 6].map((b) {
                    return ChoiceChip(
                      label: Text('$b/4'),
                      selected: beatsPerBar == b,
                      onSelected: (_) => onBeatsPerBarChanged(b),
                    );
                  }),
                  OutlinedButton(
                    onPressed: onTapTempo,
                    child: const Text('Tap'),
                  ),
                ],
              ),
              const SizedBox(height: AppTheme.spacingSm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onTogglePlay,
                  icon: Icon(
                    isRunning ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(isRunning ? 'Stoppe le Métronome' : 'Démarre le Métronome'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
