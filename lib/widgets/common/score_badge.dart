// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../theme/theme.dart';

class ScoreBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool highlighted;
  final bool isWarning;

  const ScoreBadge({
    super.key,
    required this.label,
    this.icon,
    this.highlighted = false,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    final bgColor = isWarning
        ? colors.secondaryContainer
        : highlighted
            ? colors.primaryContainer
            : colors.surfaceContainerHigh;
    final fgColor = isWarning
        ? colors.onSecondaryContainer
        : highlighted
            ? colors.onPrimaryContainer
            : appColors.subtleText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSm,
        vertical: AppTheme.spacingXs,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppTheme.iconXs, color: fgColor),
            const SizedBox(width: AppTheme.spacingXs),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: fgColor),
          ),
        ],
      ),
    );
  }
}
