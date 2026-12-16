import 'dart:convert';
import 'dart:typed_data';

import '../models/score_models.dart';

class ScoreImportException implements Exception {
  final String message;
  const ScoreImportException(this.message);

  @override
  String toString() => message;
}

class ScoreImportService {
  static const textExtensions = ['cho', 'chordpro', 'crd', 'pro', 'chopro', 'txt'];
  static const imageExtensions = ['png', 'jpg', 'jpeg', 'webp'];
  static const pickerExtensions = [...textExtensions, ...imageExtensions, 'pdf'];
  static const maxImageBytes = 2 * 1024 * 1024;

  static const _lyricArtwork = 'assets/images/acoustic_guitar.jpg';
  static const _imageArtwork = 'assets/images/classical_stand.jpg';

  ScoreItem fromFile({required String fileName, required Uint8List bytes}) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
    final baseName = (dot == -1 ? fileName : fileName.substring(0, dot)).trim();
    final fallbackTitle = baseName.isEmpty ? 'Untitled score' : baseName;

    if (ext == 'pdf') {
      if (bytes.isEmpty) {
        throw const ScoreImportException('The PDF file is empty.');
      }
      return _build(
        title: fallbackTitle,
        composer: 'Unknown',
        keySignature: 'C',
        bpm: 100,
        genre: 'Imported',
        fileType: ScoreFileType.pdf,
        artwork: _imageArtwork,
        imageBytes: bytes,
      );
    }

    if (imageExtensions.contains(ext)) {
      if (bytes.isEmpty) {
        throw const ScoreImportException('The image file is empty.');
      }
      if (bytes.length > maxImageBytes) {
        throw const ScoreImportException(
          'Image is larger than 2 MB. Choose a smaller scan.',
        );
      }
      return _build(
        title: fallbackTitle,
        composer: 'Unknown',
        keySignature: 'C',
        bpm: 100,
        genre: 'Imported',
        fileType: ScoreFileType.image,
        artwork: _imageArtwork,
        imageBytes: bytes,
      );
    }

    if (textExtensions.contains(ext)) {
      final content = utf8.decode(bytes, allowMalformed: true).trim();
      if (content.isEmpty) {
        throw const ScoreImportException('The file is empty.');
      }
      return _build(
        title: _directive(content, ['titre', 't']) ?? fallbackTitle,
        composer: _directive(content, ['compositeur', 'artiste']) ?? 'Inconnu',
        keySignature: _directive(content, ['clé']) ?? 'C',
        bpm: int.tryParse(_directive(content, ['tempo']) ?? '') ?? 100,
        genre: 'Importé',
        fileType: ScoreFileType.chordPro,
        artwork: _lyricArtwork,
        chordPro: content,
      );
    }

    throw ScoreImportException(
      'Type de fichier non supporté ".$ext". Utiliser ChordPro/text (.cho, .chordpro, .txt) ou une image (.png, .jpg).',
    );
  }

  ScoreItem createLeadSheet({
    required String title,
    required String composer,
    required String keySignature,
    required int bpm,
    required String genre,
    required String content,
  }) {
    return _build(
      title: title,
      composer: composer.trim().isEmpty ? 'Inconnu' : composer.trim(),
      keySignature: keySignature,
      bpm: bpm,
      genre: genre.trim().isEmpty ? 'Autre' : genre.trim(),
      fileType: ScoreFileType.chordPro,
      artwork: _lyricArtwork,
      chordPro: content.trim(),
    );
  }

  String? _directive(String content, List<String> names) {
    for (final name in names) {
      final match = RegExp(
        '\\{\\s*$name\\s*:\\s*([^}]*)\\}',
        caseSensitive: false,
      ).firstMatch(content);
      final value = match?.group(1)?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  ScoreItem _build({
    required String title,
    required String composer,
    required String keySignature,
    required int bpm,
    required String genre,
    required ScoreFileType fileType,
    required String artwork,
    String? chordPro,
    Uint8List? imageBytes,
  }) {
    return ScoreItem(
      id: 'utilisateur-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      subtitle: fileType == ScoreFileType.chordPro
          ? 'Partition mélodique'
          : fileType == ScoreFileType.pdf
          ? 'Partition PDF'
          : 'Partition importée',
      composer: composer,
      artist: '',
      keySignature: keySignature,
      timeSignature: '4/4',
      bpm: bpm.clamp(30, 300),
      genre: genre,
      collection: 'Ma Librarie',
      difficulty: 'Intermédiaire',
      rating: 0,
      totalSourcePages: 1,
      pageOrder: const [0],
      cropMargins: false,
      fileType: fileType,
      artworkAsset: artwork,
      audioTrackTitle: '${title.trim()} Practice Backing',
      audioDurationSec: 180,
      chordProContent: chordPro,
      bookmarks: const [],
      linkPoints: const [],
      annotations: const [],
      sourceFolder: 'Mes partitions',
      keywords: '',
      year: DateTime.now().year,
      imageBytes: imageBytes,
    );
  }
}