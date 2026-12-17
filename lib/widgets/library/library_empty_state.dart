// ignore: deprecated_member_use, depend_on_referenced_packages
import 'package:flutter/material.dart';
import '../../theme/theme.dart';

class LibraryEmptyState extends StatelessWidget {
  final VoidCallback onAddScore;

  const LibraryEmptyState({super.key, required this.onAddScore});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtleColor = theme.extension<AppColorsExtension>()?.subtleText ??
        theme.colorScheme.onSurfaceVariant;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.library_music_outlined,
            size: AppTheme.iconXl,
            color: subtleColor,
          ),
          const SizedBox(height: AppTheme.spacingSm),
          Text('Votre bibliothèque est vide', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppTheme.spacingXs),
          Text(
            'Importez un fichier ou rédigez une partition simplifiée pour commencer.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: subtleColor,
            ),
          ),
          const SizedBox(height: AppTheme.spacingMd),
          FilledButton.icon(
            onPressed: onAddScore,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter une partition'),
          ),
        ],
      ),
    );
  }
}