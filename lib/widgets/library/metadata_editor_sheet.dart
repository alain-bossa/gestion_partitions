import 'dart:io';

import 'package:file_picker/file_picker.dart';
// ignore: deprecated_member_use, depend_on_referenced_packages
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class MetadataEditorSheet extends StatefulWidget {
  final ScoreItem score;
  final ValueChanged<ScoreItem> onSave;

  const MetadataEditorSheet({
    super.key,
    required this.score,
    required this.onSave,
  });

  @override
  State<MetadataEditorSheet> createState() => _MetadataEditorSheetState();
}

class _MetadataEditorSheetState extends State<MetadataEditorSheet> {
  late ScoreItem _draftScore = widget.score;

  late final TextEditingController _title = TextEditingController(
    text: widget.score.title,
  );
  late final TextEditingController _composer = TextEditingController(
    text: widget.score.composer,
  );
  late final TextEditingController _artist = TextEditingController(
    text: widget.score.artist,
  );
  late final TextEditingController _key = TextEditingController(
    text: widget.score.keySignature,
  );
  late final TextEditingController _timeSig = TextEditingController(
    text: widget.score.timeSignature,
  );
  late final TextEditingController _bpm = TextEditingController(
    text: '${widget.score.bpm}',
  );
  late final TextEditingController _genre = TextEditingController(
    text: widget.score.genre,
  );
  late final TextEditingController _collection = TextEditingController(
    text: widget.score.collection,
  );
  late final TextEditingController _keywords = TextEditingController(
    text: widget.score.keywords,
  );

  late int _rating = widget.score.rating;
  int _selectedTab = 0;

  @override
  void dispose() {
    _title.dispose();
    _composer.dispose();
    _artist.dispose();
    _key.dispose();
    _timeSig.dispose();
    _bpm.dispose();
    _genre.dispose();
    _collection.dispose();
    _keywords.dispose();
    super.dispose();
  }

  void _save() {
    final parsedBpm = int.tryParse(_bpm.text.trim()) ?? _draftScore.bpm;
    final updated = _draftScore.copyWith(
      title: _title.text.trim().isEmpty ? _draftScore.title : _title.text.trim(),
      composer: _composer.text.trim(),
      artist: _artist.text.trim(),
      keySignature: _key.text.trim(),
      timeSignature: _timeSig.text.trim(),
      bpm: parsedBpm.clamp(30, 300),
      genre: _genre.text.trim(),
      collection: _collection.text.trim(),
      keywords: _keywords.text.trim(),
      rating: _rating,
    );
    widget.onSave(updated);
    Navigator.pop(context);
  }

  Future<void> _pickAudioFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a', 'flac'],
    );
    if (files.isEmpty) return;

    final picked = files.first;
    final sourcePath = picked.path;
    if (sourcePath == null) return;

    final appDir = await getApplicationDocumentsDirectory();
    final audioDir = Directory(p.join(appDir.path, 'practice_audio'));
    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    final fileName = '${widget.score.id}_${p.basename(sourcePath)}';
    final destPath = p.join(audioDir.path, fileName);
    await File(sourcePath).copy(destPath);

    final titleWithoutExt = p.basenameWithoutExtension(picked.name);

    if (!mounted) return;
    setState(() {
      _draftScore = _draftScore.copyWith(
        audioFilePath: destPath,
        audioTrackTitle: titleWithoutExt,
      );
    });
  }

  void _clearAudioFile() {
    setState(() {
      _draftScore = _draftScore.copyWith(
        clearAudioFilePath: true,
        audioTrackTitle: '${widget.score.title} Practice Loop',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final hasCustomAudio =
        _draftScore.audioFilePath != null && _draftScore.audioFilePath!.isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Métadonnées de la partition',
                      style: theme.textTheme.titleLarge,
                    ),
                    Text(
                      _draftScore.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: appColors.subtleText,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Annuler'),
              ),
              const SizedBox(width: AppTheme.spacingXs),
              FilledButton(
                onPressed: _save,
                child: const Text('Sauver'),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Champs')),
              ButtonSegment(value: 1, label: Text('Fichiers & Audio')),
              ButtonSegment(value: 2, label: Text('MIDI')),
            ],
            selected: {_selectedTab},
            onSelectionChanged: (v) => setState(() => _selectedTab = v.first),
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Flexible(
            child: SingleChildScrollView(
              child: switch (_selectedTab) {
                0 => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('Notation', style: theme.textTheme.labelLarge),
                        const SizedBox(width: AppTheme.spacingMd),
                        ...List.generate(5, (i) {
                          final filled = i < _rating;
                          return IconButton(
                            onPressed: () => setState(() => _rating = i + 1),
                            icon: Icon(
                              filled
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: filled
                                  ? colors.primary
                                  : appColors.subtleText,
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    TextField(
                      controller: _title,
                      decoration: const InputDecoration(labelText: 'Titre'),
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _composer,
                            decoration: const InputDecoration(
                              labelText: 'Compositeur',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: TextField(
                            controller: _artist,
                            decoration: const InputDecoration(
                              labelText: 'Artiste',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _key,
                            decoration: const InputDecoration(
                              labelText: 'Clé',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: TextField(
                            controller: _timeSig,
                            decoration: const InputDecoration(
                              labelText: 'Signature',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: TextField(
                            controller: _bpm,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'BPM',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _genre,
                            decoration: const InputDecoration(
                              labelText: 'Genre',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: TextField(
                            controller: _collection,
                            decoration: const InputDecoration(
                              labelText: 'Collection',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.spacingSm),
                    TextField(
                      controller: _keywords,
                      decoration: const InputDecoration(
                        labelText: 'Mots clés',
                      ),
                    ),
                  ],
                ),
                1 => Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.folder_outlined),
                      title: const Text('Dossier de stockage lié'),
                      subtitle: Text(_draftScore.sourceFolder),
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('Format et ordre des pages'),
                      subtitle: Text(
                        '${_draftScore.fileType.name.toUpperCase()} · ${_draftScore.pageOrder.length} active pages (${_draftScore.cropMargins ? "Margins Cropped" : "Full Margins"})',
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.audio_file_outlined),
                      title: const Text('Audio associé à l\'exercice'),
                      subtitle: Text(
                        hasCustomAudio
                            ? '${_draftScore.audioTrackTitle} (${p.basename(_draftScore.audioFilePath!)})'
                            : '${_draftScore.audioTrackTitle} · Appuyez pour choisir un fichier audio',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (hasCustomAudio)
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Supprimer l’audio associé',
                              onPressed: _clearAudioFile,
                            ),
                          const Icon(Icons.folder_open_rounded),
                        ],
                      ),
                      onTap: _pickAudioFile,
                    ),
                  ],
                ),
                _ => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingMd),
                    child: Row(
                      children: [
                        Icon(
                          Icons.piano_rounded,
                          color: colors.primary,
                          size: AppTheme.iconLg,
                        ),
                        const SizedBox(width: AppTheme.spacingMd),
                        Expanded(
                          child: Text(
                            'USB MIDI program-change est prévu ultérieurement.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: appColors.subtleText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}