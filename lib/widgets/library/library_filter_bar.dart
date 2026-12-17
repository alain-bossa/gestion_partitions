// ignore: deprecated_member_use, depend_on_referenced_packages
import 'package:flutter/material.dart';
import '../../theme/theme.dart';

class LibraryFilterBar extends StatefulWidget {
  final String searchQuery;
  final String selectedGenre;
  final String selectedKey;
  final String selectedFileType;
  final String sortBy;
  final List<String> genres;
  final List<String> keys;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onGenreSelected;
  final ValueChanged<String> onKeySelected;
  final ValueChanged<String> onFileTypeSelected;
  final ValueChanged<String> onSortChanged;
  final VoidCallback onClearFilters;

  const LibraryFilterBar({
    super.key,
    required this.searchQuery,
    required this.selectedGenre,
    required this.selectedKey,
    required this.selectedFileType,
    required this.sortBy,
    required this.genres,
    required this.keys,
    required this.onSearchChanged,
    required this.onGenreSelected,
    required this.onKeySelected,
    required this.onFileTypeSelected,
    required this.onSortChanged,
    required this.onClearFilters,
  });

  @override
  State<LibraryFilterBar> createState() => _LibraryFilterBarState();
}

class _LibraryFilterBarState extends State<LibraryFilterBar> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.searchQuery,
  );

  @override
  void didUpdateWidget(covariant LibraryFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _controller.text) {
      _controller.text = widget.searchQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      widget.searchQuery.isNotEmpty ||
      widget.selectedGenre != 'All' ||
      widget.selectedKey != 'All' ||
      widget.selectedFileType != 'All';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: widget.onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Rechercher par titre, compositeur, mots-clés...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: widget.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          tooltip: 'Effacer la recherche',
                          onPressed: () {
                            _controller.clear();
                            widget.onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingSm),
            PopupMenuButton<String>(
              initialValue: widget.sortBy,
              tooltip: 'Tri des partitions',
              onSelected: widget.onSortChanged,
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'Titre', child: Text('Tri: Titre')),
                PopupMenuItem(value: 'Compositeur', child: Text('Tri: Compositeur')),
                PopupMenuItem(value: 'Notation', child: Text('Tri: Notation')),
                PopupMenuItem(value: 'BPM', child: Text('Tri: Tempo (BPM)')),
              ],
              child: Container(
                height: AppTheme.inputHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingMd,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sort_rounded,
                      size: AppTheme.iconSm,
                      color: colors.primary,
                    ),
                    const SizedBox(width: AppTheme.spacingXs),
                    Text(widget.sortBy, style: theme.textTheme.labelMedium),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...widget.genres.map(
                (genre) => Padding(
                  padding: const EdgeInsets.only(right: AppTheme.spacingXs),
                  child: ChoiceChip(
                    label: Text(genre == 'Tous' ? 'Tous les Genres' : genre),
                    selected: widget.selectedGenre == genre,
                    onSelected: (_) => widget.onGenreSelected(genre),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingXs),
              PopupMenuButton<String>(
                initialValue: widget.selectedKey,
                tooltip: 'Filtrer par tonalité',
                onSelected: widget.onKeySelected,
                itemBuilder: (context) => widget.keys
                    .map(
                      (k) => PopupMenuItem(
                        value: k,
                        child: Text(k == 'Tous' ? 'Toutes les Clés' : 'Clé : $k'),
                      ),
                    )
                    .toList(),
                child: Chip(
                  avatar: Icon(
                    Icons.music_note_rounded,
                    size: AppTheme.iconXs,
                    color: widget.selectedKey == 'Tous'
                        ? colors.onSurfaceVariant
                        : colors.primary,
                  ),
                  label: Text(
                    widget.selectedKey == 'Tous'
                        ? 'N\'importe quelle clé'
                        : 'Clé ${widget.selectedKey}',
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spacingXs),
              PopupMenuButton<String>(
                initialValue: widget.selectedFileType,
                tooltip: 'Filtrer par format de fichier',
                onSelected: widget.onFileTypeSelected,
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'Tous', child: Text('Tous les Formats')),
                  PopupMenuItem(value: 'pdf', child: Text('partitions PDF')),
                  PopupMenuItem(value: 'chordPro', child: Text('ChordPro')),
                  PopupMenuItem(value: 'image', child: Text('Partitions Image')),
                ],
                child: Chip(
                  avatar: Icon(
                    Icons.description_rounded,
                    size: AppTheme.iconXs,
                    color: widget.selectedFileType == 'Tous'
                        ? colors.onSurfaceVariant
                        : colors.primary,
                  ),
                  label: Text(
                    widget.selectedFileType == 'Tous'
                        ? 'Tous les Formats'
                        : widget.selectedFileType.toUpperCase(),
                  ),
                ),
              ),
              if (_hasActiveFilters) ...[
                const SizedBox(width: AppTheme.spacingXs),
                TextButton.icon(
                  onPressed: widget.onClearFilters,
                  icon: const Icon(Icons.filter_alt_off_rounded),
                  label: const Text('Reset'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
