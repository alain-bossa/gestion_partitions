// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class AnnotationToolbar extends StatelessWidget {
  final AnnotationTool activeTool;
  final int activeColorIndex;
  final double strokeWidth;
  final double strokeOpacity;
  final String activeStamp;
  final bool canUndo;
  final bool canRedo;
  final ValueChanged<AnnotationTool> onSelectTool;
  final ValueChanged<int> onSelectColor;
  final ValueChanged<double> onStrokeWidthChanged;
  final ValueChanged<double> onStrokeOpacityChanged;
  final ValueChanged<String> onSelectStamp;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClearPage;

  const AnnotationToolbar({
    super.key,
    required this.activeTool,
    required this.activeColorIndex,
    required this.strokeWidth,
    required this.strokeOpacity,
    required this.activeStamp,
    required this.canUndo,
    required this.canRedo,
    required this.onSelectTool,
    required this.onSelectColor,
    required this.onStrokeWidthChanged,
    required this.onStrokeOpacityChanged,
    required this.onSelectStamp,
    required this.onUndo,
    required this.onRedo,
    required this.onClearPage,
  });

  static const _stamps = ['f', 'p', 'pp', 'cresc.', '𝄋', '𝄐'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    final palette = [
      appColors.annotationRed,
      appColors.annotationBlue,
      appColors.annotationGreen,
      appColors.annotationAmber,
    ];

    return Card(
      color: colors.surfaceContainer.withValues(alpha: AppTheme.opacityOverlay),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingSm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ToolButton(
                    icon: Icons.edit_rounded,
                    tooltip: 'Stylo à main levée',
                    selected: activeTool == AnnotationTool.pen,
                    onTap: () => onSelectTool(AnnotationTool.pen),
                  ),
                  _ToolButton(
                    icon: Icons.highlight_rounded,
                    tooltip: 'Surligneur',
                    selected: activeTool == AnnotationTool.highlighter,
                    onTap: () => onSelectTool(AnnotationTool.highlighter),
                  ),
                  _ToolButton(
                    icon: Icons.circle_outlined,
                    tooltip: 'Forme circulaire',
                    selected: activeTool == AnnotationTool.circle,
                    onTap: () => onSelectTool(AnnotationTool.circle),
                  ),
                  _ToolButton(
                    icon: Icons.crop_square_rounded,
                    tooltip: 'Forme Rectangle',
                    selected: activeTool == AnnotationTool.rectangle,
                    onTap: () => onSelectTool(AnnotationTool.rectangle),
                  ),
                  _ToolButton(
                    icon: Icons.music_note_rounded,
                    tooltip: 'Timbre musical',
                    selected: activeTool == AnnotationTool.stamp,
                    onTap: () => onSelectTool(AnnotationTool.stamp),
                  ),
                  _ToolButton(
                    icon: Icons.sticky_note_2_outlined,
                    tooltip: 'Note textuelle',
                    selected: activeTool == AnnotationTool.textNote,
                    onTap: () => onSelectTool(AnnotationTool.textNote),
                  ),
                  const SizedBox(width: AppTheme.spacingSm),
                  IconButton(
                    icon: const Icon(Icons.undo_rounded),
                    tooltip: 'Undo annotation',
                    onPressed: canUndo ? onUndo : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.redo_rounded),
                    tooltip: 'Redo annotation',
                    onPressed: canRedo ? onRedo : null,
                  ),
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: appColors.danger),
                    tooltip: 'Effacer les repères de page',
                    onPressed: onClearPage,
                  ),
                ],
              ),
            ),
            const Divider(),
            const SizedBox(height: AppTheme.spacingXs),
            Row(
              children: [
                ...palette.asMap().entries.map((entry) {
                  final selected = entry.key == activeColorIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppTheme.spacingSm),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      onTap: () => onSelectColor(entry.key),
                      child: Container(
                        width: AppTheme.iconMd,
                        height: AppTheme.iconMd,
                        decoration: BoxDecoration(
                          color: entry.value,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? colors.onSurface
                                : colors.outlineVariant,
                            width: selected
                                ? AppTheme.borderThick
                                : AppTheme.borderDefault,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                Expanded(
                  child: Slider(
                    value: strokeWidth,
                    min: 1.5,
                    max: 8.0,
                    onChanged: onStrokeWidthChanged,
                  ),
                ),
                Text(
                  '${strokeWidth.toStringAsFixed(1)}px',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            if (activeTool == AnnotationTool.stamp)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _stamps.map((stamp) {
                    return Padding(
                      padding: const EdgeInsets.only(right: AppTheme.spacingXs),
                      child: ChoiceChip(
                        label: Text(stamp),
                        selected: activeStamp == stamp,
                        onSelected: (_) => onSelectStamp(stamp),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ToolButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: selected ? colors.primaryContainer : null,
        foregroundColor: selected
            ? colors.onPrimaryContainer
            : colors.onSurface,
      ),
      icon: Icon(icon),
    );
  }
}
