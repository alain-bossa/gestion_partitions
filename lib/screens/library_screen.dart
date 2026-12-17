import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:gestion_partitions/screens/a_propos_grid_view.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/score_models.dart';
import '../providers/library_provider.dart';
import '../services/picker_web_options.dart';
import '../theme/responsive_layout.dart';
import '../theme/theme.dart';
import '../widgets/common/library_score_tile.dart';
import '../widgets/library/add_score_sheet.dart';
import '../widgets/library/library_empty_state.dart';
import '../widgets/library/library_filter_bar.dart';
import '../widgets/library/metadata_editor_sheet.dart';
import '../widgets/library/setlist_collection_view.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  int _selectedTab = 0;
  final ScrollController _songsScroll = ScrollController();

  @override
  void dispose() {
    _songsScroll.dispose();
    super.dispose();
  }

  void _openScore(
      String scoreId, {
        List<String>? setlistScoreIds,
        int? setlistIndex,
      }) {
    context.push(
      '/score/$scoreId',
      extra: setlistScoreIds != null
          ? <String, dynamic>{
        'setlistScoreIds': setlistScoreIds,
        'setlistIndex': setlistIndex ?? 0,
      }
          : null,
    );
  }

  void _openMetadataEditor(ScoreItem score) {
    final library = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MetadataEditorSheet(
        score: score,
        onSave: library.updateScore,
      ),
    );
  }

  void _openAddSheet() {
    final library = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => AddScoreSheet(
        onImport: () {
          Navigator.pop(sheetContext);
          _importFiles();
        },
        onCreate: library.createLeadSheet,
      ),
    );
  }

  Future<void> _importFiles() async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: LibraryProvider.importExtensions,
        webOptions: pickerWebOptions(),
      );
      if (files.isEmpty) return;
      var imported = 0;
      final problems = <String>[];
      for (final file in files) {
        try {
          final bytes = await file.readAsBytes();
          await library.importFile(fileName: file.name, bytes: bytes);
          imported++;
        } catch (e) {
          problems.add('${file.name}: $e');
        }
      }
      final summary = [
        if (imported > 0) 'Imported $imported score${imported == 1 ? '' : 's'}.',
        ...problems,
      ].join('\n');
      messenger.showSnackBar(SnackBar(content: Text(summary)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Import failed: $e')));
    }
  }

  Future<void> _confirmDelete(ScoreItem score) async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer la partition ?'),
        content: Text(
          '"${score.title}" sera supprimée de la Liste avec ses annotations. Pas de retour en arrière.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await library.deleteScore(score.id);
      messenger.showSnackBar(
        SnackBar(content: Text('Deleted "${score.title}".')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not delete score: $e')),
      );
    }
  }

  Future<void> _handleBackupAll() async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final savedUri = await library.backupAll();
      if (!mounted) return;
      // Sur le Web, le téléchargement ne renvoie aucun chemin.
      if (kIsWeb || savedUri != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(kIsWeb
              ? 'Sauvegarde envoyée dans les téléchargements.'
              : 'Sauvegarde enregistrée : $savedUri')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur de sauvegarde : $e')),
      );
    }
  }

  Future<void> _handleRestoreAll() async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restaurer une sauvegarde'),
        content: const Text(
          'Les données actuelles de la bibliothèque seront remplacées par celles de la sauvegarde ZIP. Continuer ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restaurer'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final restored = await library.restoreAll();
      if (!mounted) return;
      if (restored) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Bibliothèque restaurée avec succès.')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur de restauration : $e')),
      );
    }
  }

  Future<void> _handleExportScore(ScoreItem score) async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final savedUri = await library.exportScoreWithNotes(score);
      if (!mounted) return;
      if (kIsWeb || savedUri != null) {
        messenger.showSnackBar(
          SnackBar(content: Text(kIsWeb
              ? '"${score.title}" envoyée dans les téléchargements.'
              : '"${score.title}" exportée : $savedUri')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur d\'export : $e')),
      );
    }
  }

  Future<void> _handleMergeBackup() async {
    final library = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final overwriteDuplicates = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Charger une sauvegarde (sans effacer)'),
        content: const Text(
          'Les partitions et listes de la sauvegarde seront ajoutées à votre bibliothèque actuelle.\n\n'
              'Comment traiter les partitions déjà présentes ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: const Text('Annuler'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ignorer les doublons'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remplacer les doublons'),
          ),
        ],
      ),
    );

    if (overwriteDuplicates == null || !mounted) return;

    try {
      final result = await library.mergeBackup(
        overwriteDuplicates: overwriteDuplicates,
      );
      if (!mounted) return;
      if (result != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Fusion terminée : ${result.added} ajoutée(s), '
                  '${result.replaced} remplacée(s), ${result.skipped} ignorée(s).',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur lors du chargement de la sauvegarde : $e')),
      );
    }
  }

  Future<void> _exportSetlist(BuildContext context, SetlistItem setlist) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final uri = await context
          .read<LibraryProvider>()
          .exportSetlistWithScores(setlist);
      if (!context.mounted) return;
      if (uri != null) {
        messenger.showSnackBar(
          SnackBar(content: Text('Liste "${setlist.name}" exportée en ZIP.')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur lors de l\'export de la liste : $e')),
      );
    }
  }

  void _jumpToLetter(String letter, List<ScoreItem> scores) {
    const rowHeight = 35.0;
    final idx = scores.indexWhere(
          (s) => s.title.toUpperCase().startsWith(letter),
    );
    if (idx == -1 || !_songsScroll.hasClients) return;

    final maxScroll = _songsScroll.position.maxScrollExtent;
    final targetOffset = (idx * rowHeight).clamp(0.0, maxScroll);

    _songsScroll.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  static const _destinations = [
    (Icons.library_music_rounded, 'Partitions'),
    (Icons.queue_music_rounded, 'Listes'),
    (Icons.collections_bookmark_rounded, 'Collections'),
    (Icons.auto_awesome_rounded, 'Aide'),
  ];

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final isWide = !ResponsiveLayout.isMobileLayout(context);

    final bodyContent = library.isLoading
        ? const Center(child: CircularProgressIndicator())
        : library.error != null
        ? Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(library.error!, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppTheme.spacingMd),
          FilledButton(
            onPressed: library.loadLibrary,
            child: const Text('Essayer de nouveau'),
          ),
        ],
      ),
    )
        : Padding(
      padding: ResponsiveLayout.getPadding(context),
      child: ResponsiveLayout.constrain(
        switch (_selectedTab) {
          0 => _SongsTabContent(
            scores: library.filteredScores,
            scrollController: _songsScroll,
            library: library,
            onOpenScore: _openScore,
            onEditMetadata: _openMetadataEditor,
            onExportScore: _handleExportScore,
            onDeleteScore: _confirmDelete,
            onAddScore: _openAddSheet,
            onJumpToLetter: (letter) =>
                _jumpToLetter(letter, library.filteredScores),
          ),
          1 => SetlistListView(
            setlists: library.setlists,
            allScores: library.scores,
            onOpenScore: _openScore,
            onOpenSetlistScore: _openScore,
            onCreateSetlist: library.createSetlist,
            onToggleScoreInSetlist: library.toggleScoreInSetlist,
            onReorderScoreInSetlist: library.reorderScoresInSetlist,
            onDeleteSetlist: library.deleteSetlist,
          ),
          2 => CollectionGridView(
            collections: library.availableCollections,
            allScores: library.scores,
            onOpenScore: _openScore,
          ),
          _ => AProposGridView(
          ),
        },
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.music_note_rounded, color: colors.primary),
            const SizedBox(width: AppTheme.spacingSm),
            const Text('Gestion de partitions'),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Sauvegarde et restauration',
            icon: const Icon(Icons.settings_backup_restore_rounded),
            onSelected: (value) {
              if (value == 'backup') {
                _handleBackupAll();
              } else if (value == 'restore') {
                _handleRestoreAll();
              } else if(value == 'merge') {
                _handleMergeBackup();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'backup',
                child: ListTile(
                  leading: Icon(Icons.save_alt_rounded),
                  title: Text('Sauvegarder tout (ZIP)'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'restore',
                child: ListTile(
                  leading: Icon(Icons.restore_rounded),
                  title: Text('Restaurer tout (ZIP)'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'merge',
                child: ListTile(
                  leading: Icon(Icons.restore_rounded),
                  title: Text('Charger les partitions du fichier (ZIP)'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: library.isDarkTheme
                ? 'Bascule en mode clair'
                : 'Bascule en mode sombre',
            onPressed: library.toggleThemeMode,
            icon: Icon(
              library.isDarkTheme
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppTheme.spacingSm),
            child: Chip(
              label: Text(
                '${library.scores.length} scores',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: appColors.subtleText,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton:
      library.isLoading || library.error != null || _selectedTab != 0
          ? null
          : FloatingActionButton.extended(
        onPressed: _openAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajouter une partition'),
      ),
      body: SafeArea(
        child: isWide
            ? Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedTab,
              onDestinationSelected: (i) =>
                  setState(() => _selectedTab = i),
              labelType: NavigationRailLabelType.all,
              destinations: _destinations
                  .map(
                    (d) => NavigationRailDestination(
                  icon: Icon(d.$1),
                  label: Text(d.$2),
                ),
              )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: bodyContent),
          ],
        )
            : bodyContent,
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (i) => setState(() => _selectedTab = i),
        destinations: _destinations
            .map(
              (d) => NavigationDestination(
            icon: Icon(d.$1),
            label: d.$2,
          ),
        )
            .toList(),
      ),
    );
  }
}

class _SongsTabContent extends StatelessWidget {
  final List<ScoreItem> scores;
  final ScrollController scrollController;
  final LibraryProvider library;
  final ValueChanged<String> onOpenScore;
  final ValueChanged<ScoreItem> onEditMetadata;
  final ValueChanged<ScoreItem> onExportScore;
  final ValueChanged<ScoreItem> onDeleteScore;
  final VoidCallback onAddScore;
  final ValueChanged<String> onJumpToLetter;

  const _SongsTabContent({
    required this.scores,
    required this.scrollController,
    required this.library,
    required this.onOpenScore,
    required this.onEditMetadata,
    required this.onExportScore,
    required this.onDeleteScore,
    required this.onAddScore,
    required this.onJumpToLetter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final letters = {
      for (final s in scores)
        if (s.title.isNotEmpty) s.title[0].toUpperCase(),
    }.toList()
      ..sort();

    if (library.scores.isEmpty) {
      return LibraryEmptyState(onAddScore: onAddScore);
    }

    return Column(
      children: [
        LibraryFilterBar(
          searchQuery: library.searchQuery,
          selectedGenre: library.selectedGenre,
          selectedKey: library.selectedKey,
          selectedFileType: library.selectedFileType,
          sortBy: library.sortBy,
          genres: library.availableGenres,
          keys: library.availableKeys,
          onSearchChanged: library.setSearchQuery,
          onGenreSelected: library.setGenreFilter,
          onKeySelected: library.setKeyFilter,
          onFileTypeSelected: library.setFileTypeFilter,
          onSortChanged: library.setSortBy,
          onClearFilters: library.clearFilters,
        ),
        const SizedBox(height: AppTheme.spacingXs),
        Expanded(
          child: scores.isEmpty
              ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: AppTheme.iconXl,
                  color: appColors.subtleText,
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Text(
                  'Aucune partition ne correspond à votre filtre',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppTheme.spacingSm),
                OutlinedButton(
                  onPressed: library.clearFilters,
                  child: const Text('Effacer les filtres'),
                ),
              ],
            ),
          )
              : Row(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.only(
                    bottom: AppTheme.spacingXl * 3,
                  ),
                  itemCount: scores.length,
                  itemBuilder: (context, index) {
                    final score = scores[index];
                    return LibraryScoreTile(
                      score: score,
                      onOpen: () => onOpenScore(score.id),
                      onEditMetadata: () => onEditMetadata(score),
                      onExport: () => onExportScore(score),
                      onDelete: () => onDeleteScore(score),
                    );
                  },
                ),
              ),
              if (letters.length > 1)
                Container(
                  width: AppTheme.indexRailWidth,
                  margin: const EdgeInsets.only(
                    left: AppTheme.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(
                      AppTheme.radiusPill,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: letters.map((letter) {
                      return InkWell(
                        onTap: () => onJumpToLetter(letter),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTheme.spacingXs,
                          ),
                          child: Text(
                            letter,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}