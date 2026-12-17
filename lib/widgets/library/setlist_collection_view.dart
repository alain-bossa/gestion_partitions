// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:gestion_partitions/providers/library_provider.dart';
import 'package:http/http.dart';
import 'package:provider/provider.dart';

import '../../models/score_models.dart';
import '../../theme/theme.dart';
import '../common/score_badge.dart';

class SetlistListView extends StatelessWidget {
  final List<SetlistItem> setlists;
  final List<ScoreItem> allScores;
  final ValueChanged<String> onOpenScore;
  final Future<void> Function(String name, String venue) onCreateSetlist;
  final Future<void> Function(String setlistId, String scoreId)
  onToggleScoreInSetlist;
  final Future<void> Function(String setlistId, int oldIndex, int newIndex)?
  onReorderScoreInSetlist;
  final Future<void> Function(String setlistId)? onDeleteSetlist;
  final void Function(
    String scoreId, {
    List<String>? setlistScoreIds,
    int? setlistIndex,
  })?

  onOpenSetlistScore;

  const SetlistListView({
    super.key,
    required this.setlists,
    required this.allScores,
    required this.onOpenScore,
    required this.onCreateSetlist,
    required this.onToggleScoreInSetlist,
    this.onReorderScoreInSetlist,
    this.onDeleteSetlist,
    this.onOpenSetlistScore,
  });

  ScoreItem? _findScore(String id) {
    for (final s in allScores) {
      if (s.id == id) return s;
    }
    return null;
  }

  void _openItem(
    String scoreId, {
    List<String>? setlistScoreIds,
    int? setlistIndex,
  }) {
    if (onOpenSetlistScore != null) {
      onOpenSetlistScore!(
        scoreId,
        setlistScoreIds: setlistScoreIds,
        setlistIndex: setlistIndex,
      );
    } else {
      onOpenScore(scoreId);
    }
  }

  Future<void> _showNewSetlistDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final venueController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvelle Liste'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nom de la Liste'),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            TextField(
              controller: venueController,
              decoration: const InputDecoration(labelText: 'Lieu ou Session'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
    if (result == true && nameController.text.trim().isNotEmpty) {
      await onCreateSetlist(nameController.text, venueController.text);
    }
    nameController.dispose();
    venueController.dispose();
  }

  Future<void> _confirmDeleteSetlist(
    BuildContext context,
    SetlistItem setlist,
  ) async {
    if (onDeleteSetlist == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la Liste ?'),
        content: Text('Supprimer "${setlist.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await onDeleteSetlist!(setlist.id);
    }
  }

  Future<void> _showAssignScoresDialog(
    BuildContext context,
    SetlistItem setlist,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppTheme.spacingMd,
              AppTheme.spacingMd,
              AppTheme.spacingMd,
              AppTheme.spacingMd + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assigner les partitions à ${setlist.name}',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: allScores.length,
                    itemBuilder: (ctx, idx) {
                      final score = allScores[idx];
                      final currentSetlist = setlists.firstWhere(
                        (s) => s.id == setlist.id,
                        orElse: () => setlist,
                      );
                      final selected = currentSetlist.scoreIds.contains(
                        score.id,
                      );
                      return CheckboxListTile(
                        value: selected,
                        title: Text(score.title),
                        subtitle: Text(score.composer),
                        onChanged: (_) async {
                          await onToggleScoreInSetlist(setlist.id, score.id);
                          setModalState(() {});
                        },
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Exporter la liste et ses partitions (ZIP)',
                  icon: const Icon(Icons.ios_share_rounded),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final uri = await context
                          .read<LibraryProvider>()
                          .exportSetlistWithScores(setlist);
                      if (!context.mounted) return;
                      if (uri != null) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Liste "${setlist.name}" exportée en ZIP.'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (!context.mounted) return;
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text('Erreur lors de l\'export de la liste : $e'),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingXl),
      itemCount: setlists.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Ordre de passage des représentations et des répétitions soigneusement élaboré',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: appColors.subtleText,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                FilledButton.icon(
                  onPressed: () => _showNewSetlistDialog(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nouvelle Liste'),
                ),
              ],
            ),
          );
        }

        final setlist = setlists[index - 1];
        final items = setlist.scoreIds
            .map(_findScore)
            .whereType<ScoreItem>()
            .toList();

        return Card(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingSm),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusSmall,
                        ),
                      ),
                      child: Icon(
                        Icons.queue_music_rounded,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            setlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            '${setlist.venue} · ${setlist.dateLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Gérer les partitions dans la Liste',
                      onPressed: () =>
                          _showAssignScoresDialog(context, setlist),
                      icon: const Icon(Icons.playlist_add_rounded),
                    ),
                    IconButton(
                      tooltip: 'Exporter la liste et ses partitions (ZIP)',
                      icon: const Icon(Icons.ios_share_rounded),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          final uri = await context
                              .read<LibraryProvider>()
                              .exportSetlistWithScores(setlist);
                          if (!context.mounted) return;
                          if (uri != null) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Liste "${setlist.name}" exportée en ZIP.'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (!context.mounted) return;
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Erreur lors de l\'export de la liste : $e'),
                            ),
                          );
                        }
                      },
                    ),
                    if (onDeleteSetlist != null)
                      IconButton(
                        tooltip: 'Supprimer la Liste',
                        onPressed: () =>
                            _confirmDeleteSetlist(context, setlist),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: colors.error,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                if (items.isEmpty)
                  Text(
                    'Pas de partitions assignée. Cliquer sur + pour en rajouter.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: appColors.subtleText,
                    ),
                  )
                else
                  Column(
                    children: [
                      for (var idx = 0; idx < items.length; idx++) ...[
                        Builder(
                          builder: (context) {
                            final score = items[idx];
                            final canMoveUp =
                                onReorderScoreInSetlist != null && idx > 0;
                            final canMoveDown =
                                onReorderScoreInSetlist != null &&
                                    idx < items.length - 1;

                            return InkWell(
                              key: ValueKey('${setlist.id}_${score.id}_$idx'),
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusSmall,
                              ),
                              onTap: () => _openItem(
                                score.id,
                                setlistScoreIds: setlist.scoreIds,
                                setlistIndex: idx,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppTheme.spacingXs,
                                  horizontal: AppTheme.spacingXs,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      '${idx + 1}.',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacingSm),
                                    Expanded(
                                      child: Text(
                                        score.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                    const SizedBox(width: AppTheme.spacingSm),
                                    ScoreBadge(label: score.keySignature),
                                    if (onReorderScoreInSetlist != null) ...[
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Monter',
                                        icon: const Icon(
                                          Icons.arrow_upward_rounded,
                                          size: 18,
                                        ),
                                        onPressed: canMoveUp
                                            ? () => onReorderScoreInSetlist!(
                                          setlist.id,
                                          idx,
                                          idx - 1,
                                        )
                                            : null,
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: 'Descendre',
                                        icon: const Icon(
                                          Icons.arrow_downward_rounded,
                                          size: 18,
                                        ),
                                        onPressed: canMoveDown
                                            ? () => onReorderScoreInSetlist!(
                                          setlist.id,
                                          idx,
                                          idx + 2,
                                        )
                                            : null,
                                      ),
                                    ],
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: AppTheme.iconSm,
                                      color: appColors.subtleText,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingSm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _openItem(
                        items.first.id,
                        setlistScoreIds: setlist.scoreIds,
                        setlistIndex: 0,
                      ),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Démarrer la Liste depuis le début'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class CollectionGridView extends StatelessWidget {
  final List<String> collections;
  final List<ScoreItem> allScores;
  final ValueChanged<String> onOpenScore;

  const CollectionGridView({
    super.key,
    required this.collections,
    required this.allScores,
    required this.onOpenScore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingXl),
      itemCount: collections.length,
      itemBuilder: (context, index) {
        final col = collections[index];
        final items = allScores.where((s) => s.collection == col).toList();
        final cover = items.isNotEmpty
            ? items.first.artworkAsset
            : 'assets/images/classical_stand.jpg';

        return Card(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                  child: Image.asset(
                    cover,
                    width: AppTheme.thumbnailLarge,
                    height: AppTheme.thumbnailLarge,
                    cacheWidth: 192,
                    cacheHeight: 192,
                    fit: BoxFit.cover,
                    semanticLabel: '$col collection cover',
                  ),
                ),
                const SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        col,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      Text(
                        '${items.length} ${items.length == 1 ? 'partition' : 'partitions'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingXs),
                      Text(
                        items.map((e) => e.title).join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: appColors.subtleText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (items.isNotEmpty)
                  IconButton(
                    tooltip: 'Ouvrir la 11ere partition en $col',
                    onPressed: () => onOpenScore(items.first.id),
                    icon: const Icon(Icons.menu_book_rounded),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
