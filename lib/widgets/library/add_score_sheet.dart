// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/theme.dart';

typedef CreateLeadSheetCallback = Future<void> Function({
  required String title,
  required String composer,
  required String keySignature,
  required int bpm,
  required String genre,
  required String content,
});

class AddScoreSheet extends StatefulWidget {
  final VoidCallback onImport;
  final CreateLeadSheetCallback onCreate;

  const AddScoreSheet({
    super.key,
    required this.onImport,
    required this.onCreate,
  });

  @override
  State<AddScoreSheet> createState() => _AddScoreSheetState();
}

class _AddScoreSheetState extends State<AddScoreSheet> {
  static const _keys = [
    'C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B',
    'Am', 'Bm', 'Cm', 'Dm', 'Em', 'Fm', 'Gm',
  ];

  final _title = TextEditingController();
  final _composer = TextEditingController();
  final _genre = TextEditingController(text: 'Pop');
  final _bpm = TextEditingController(text: '100');
  final _content = TextEditingController();
  String _key = 'C';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _composer.dispose();
    _genre.dispose();
    _bpm.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Donnez un titre à la partition.');
      return;
    }
    if (_content.text.trim().isEmpty) {
      setState(() => _error = 'Ajoutez des paroles ou des accords.');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.onCreate(
        title: _title.text,
        composer: _composer.text,
        keySignature: _key,
        bpm: int.tryParse(_bpm.text) ?? 100,
        genre: _genre.text,
        content: _content.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible d’enregistrer la partition : $e';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd,
        AppTheme.spacingMd + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ajouter une partition', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTheme.spacingMd),
            Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(Icons.upload_file_rounded, color: colors.primary),
                title: const Text('Importer fichiers'),
                subtitle: Text(
                  'ChordPro, text (.cho, .txt), PDF, ou images (.png, .jpg)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: appColors.subtleText,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: widget.onImport,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            Text('Ou rédigez une partition simplifiée', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppTheme.spacingSm),
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Titre'),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            TextField(
              controller: _composer,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Compositeur'),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _key,
                    decoration: const InputDecoration(labelText: 'Clé'),
                    items: [
                      for (final k in _keys)
                        DropdownMenuItem(value: k, child: Text(k)),
                    ],
                    onChanged: (v) => setState(() => _key = v ?? _key),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: TextField(
                    controller: _bpm,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'BPM'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSm),
            TextField(
              controller: _genre,
              decoration: const InputDecoration(labelText: 'Genre'),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            TextField(
              controller: _content,
              minLines: 5,
              maxLines: 10,
              keyboardType: TextInputType.multiline,
              decoration: const InputDecoration(
                labelText: 'Chords & lyrics',
                alignLabelWithHint: true,
                hintText: '[C]Twinkle [G]twinkle little [Am]star',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppTheme.spacingSm),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _create,
                    child: const Text('Créer une partition'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
