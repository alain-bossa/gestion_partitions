// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';
import 'score_badge.dart';

class LibraryScoreTile extends StatelessWidget {
  final ScoreItem score;
  final VoidCallback onOpen;
  final VoidCallback onEditMetadata;
  final VoidCallback? onDelete;
  final VoidCallback? onExport;

  const LibraryScoreTile({
    super.key,
    required this.score,
    required this.onOpen,
    required this.onEditMetadata,
    this.onDelete,
    this.onExport,
  });

  String _fileTypeLabel(ScoreFileType type) {
    return switch (type) {
      ScoreFileType.pdf => 'PDF',
      ScoreFileType.chordPro => 'CHO',
      ScoreFileType.image => 'IMG',
      ScoreFileType.text => 'TXT',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.45),
            width: 0.7,
          ),
        ),
      ),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingSm,
            vertical: 3,
          ),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  score.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingXs),
              Expanded(
                flex: 2,
                child: Text(
                  score.composer,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.15,
                    color: appColors.subtleText,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingXs),
              ScoreBadge(
                label: score.keySignature,
                highlighted: true,
              ),
              const SizedBox(width: AppTheme.spacingXs),
              ScoreBadge(
                label: _fileTypeLabel(score.fileType),
                highlighted: score.fileType == ScoreFileType.chordPro,
              ),
              const SizedBox(width: 2),
              if (onDelete == null && onExport == null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: Icon(
                    Icons.tune_rounded,
                    color: colors.onSurfaceVariant,
                    size: AppTheme.iconSm,
                  ),
                  tooltip: 'Editer les métadonnées de la partition',
                  onPressed: onEditMetadata,
                )
              else
                SizedBox(
                  width: 28,
                  height: 28,
                  child: PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    iconSize: AppTheme.iconSm,
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: colors.onSurfaceVariant,
                      size: AppTheme.iconSm,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'edition':
                          onEditMetadata();
                          break;
                        case 'export':
                          onExport?.call();
                          break;
                        case 'Suppression':
                          onDelete?.call();
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edition',
                        child: Text('Edition metadonnées'),
                      ),
                      if (onExport != null)
                        const PopupMenuItem(
                          value: 'export',
                          child: Text('Export'),
                        ),
                      if (onDelete != null)
                        const PopupMenuItem(
                          value: 'Suppression',
                          child: Text('Suppression partition'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}