import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';

import '../services/picker_web_options.dart';

/// Tous les ZIP sont créés et lus en mémoire : aucun fichier temporaire,
/// le même code fonctionne sur le Web, mobile et bureau.
class BackupService {
  static const int currentSchemaVersion = 1;
  static const String appVersion = '1.0.0';

  /// 1. EXPORTER UNE PARTITION AVEC SES NOTES dans un ZIP
  Future<Uri?> exportFileWithNotes({
    required String fileName,
    required Uint8List fileBytes,
    required Map<String, dynamic> notesData,
    required String zipName,
  }) {
    final notesJson = {
      'schemaVersion': currentSchemaVersion,
      'fileName': fileName,
      'exportedAt': DateTime.now().toIso8601String(),
      'notes': notesData,
    };
    final archive = Archive()
      ..addFile(ArchiveFile.bytes(fileName, fileBytes))
      ..addFile(ArchiveFile.string(
        'notes.json',
        const JsonEncoder.withIndent('  ').convert(notesJson),
      ));

    return _save(archive, zipName, 'Exporter le fichier et ses notes');
  }

  /// 2. SAUVEGARDER TOUTE LA BIBLIOTHÈQUE au format ZIP
  Future<Uri?> backupAllToZip({
    required Map<String, dynamic> preferencesData,
    String? customZipName,
  }) {
    final manifest = {
      'appVersion': appVersion,
      'schemaVersion': currentSchemaVersion,
      'createdAt': DateTime.now().toIso8601String(),
      'keysCount': preferencesData.length,
    };
    final archive = Archive()
      ..addFile(ArchiveFile.string(
        'library_backup.json',
        jsonEncode(preferencesData),
      ))
      ..addFile(ArchiveFile.string(
        'manifest.json',
        const JsonEncoder.withIndent('  ').convert(manifest),
      ));

    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;

    return _save(
      archive,
      customZipName ?? 'scorefolio_backup_$stamp.zip',
      'Enregistrer la sauvegarde complète (ZIP)',
    );
  }

  /// 3. SÉLECTIONNER ET LIRE UNE SAUVEGARDE ZIP
  Future<Map<String, dynamic>?> pickAndExtractBackupZip() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choisir une sauvegarde ZIP',
      type: FileType.custom,
      allowedExtensions: ['zip'],
      webOptions: pickerWebOptions(),
    );
    if (picked.isEmpty) return null;

    final archive = ZipDecoder().decodeBytes(await picked.first.readAsBytes());

    String? read(String name) {
      final bytes = archive.findFile(name)?.readBytes();
      return bytes == null ? null : utf8.decode(bytes);
    }

    final manifest = read('manifest.json');
    if (manifest != null) {
      final decoded = jsonDecode(manifest) as Map<String, dynamic>;
      final schema = (decoded['schemaVersion'] as int?) ?? 1;
      if (schema > currentSchemaVersion) {
        throw Exception(
          'Sauvegarde issue d\'une version trop récente (v$schema > v$currentSchemaVersion).',
        );
      }
    }

    final data = read('library_backup.json');
    if (data == null) {
      throw Exception('Archive invalide : "library_backup.json" est introuvable.');
    }
    return jsonDecode(data) as Map<String, dynamic>;
  }

  Future<Uri?> _save(Archive archive, String zipName, String dialogTitle) {
    return FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: zipName,
      bytes: ZipEncoder().encodeBytes(archive),
    );
  }
}
