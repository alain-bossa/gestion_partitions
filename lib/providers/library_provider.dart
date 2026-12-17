import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:gestion_partitions/Backup/backup_service.dart';
import '../models/score_models.dart';
import '../repositories/library_repository.dart';
import '../services/score_import_service.dart';

class LibraryProvider extends ChangeNotifier {
  final LibraryRepository _repository;
  final ScoreImportService _importer = ScoreImportService();
  final BackupService _backupService = BackupService();

  static const importExtensions = ScoreImportService.pickerExtensions;

  LibraryProvider({required LibraryRepository repository})
      : _repository = repository;

  List<ScoreItem> _scores = [];
  List<SetlistItem> _setlists = [];
  List<ProFeatureEntry> _proFeatures = [];
  bool _isLoading = true;
  String? _error;

  String _searchQuery = '';
  String _selectedGenre = 'All';
  String _selectedKey = 'All';
  String _selectedFileType = 'All';
  String _sortBy = 'Titre';
  bool _isDarkTheme = true;

  List<ScoreItem> get scores => _scores;
  List<SetlistItem> get setlists => _setlists;
  List<ProFeatureEntry> get proFeatures => _proFeatures;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String get selectedGenre => _selectedGenre;
  String get selectedKey => _selectedKey;
  String get selectedFileType => _selectedFileType;
  String get sortBy => _sortBy;
  bool get isDarkTheme => _isDarkTheme;

  List<String> get availableGenres => [
        'All',
        ...{for (final s in _scores) s.genre},
      ];

  List<String> get availableKeys => [
        'All',
        ...{for (final s in _scores) s.keySignature},
      ];

  List<ScoreItem> get filteredScores {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = _scores.where((s) {
      if (_selectedGenre != 'All' && s.genre != _selectedGenre) return false;
      if (_selectedKey != 'All' && s.keySignature != _selectedKey) return false;
      if (_selectedFileType != 'All' &&
          s.fileType.name.toLowerCase() != _selectedFileType.toLowerCase()) {
        return false;
      }
      if (q.isEmpty) return true;
      return s.title.toLowerCase().contains(q) ||
          s.composer.toLowerCase().contains(q) ||
          s.artist.toLowerCase().contains(q) ||
          s.collection.toLowerCase().contains(q) ||
          s.keywords.toLowerCase().contains(q);
    }).toList();

    filtered.sort((a, b) {
      return switch (_sortBy) {
        'Composer' => a.composer.compareTo(b.composer),
        'Rating' => b.rating.compareTo(a.rating),
        'BPM' => a.bpm.compareTo(b.bpm),
        _ => a.title.compareTo(b.title),
      };
    });
    return filtered;
  }

  ScoreItem? findById(String id) {
    for (final s in _scores) {
      if (s.id == id) return s;
    }
    return null;
  }

  final List<String> _customCollections = [];
  final Set<String> _hiddenCollections = {};

  List<String> get availableCollections => [
    ...{
      for (final s in _scores)
        if (s.collection.trim().isNotEmpty &&
            !_hiddenCollections.contains(s.collection))
          s.collection,
      ..._customCollections.where((c) => !_hiddenCollections.contains(c)),
    },
  ];

  Future<void> deleteSetlist(String setlistId) async {
    _setlists = _setlists.where((s) => s.id != setlistId).toList();
    notifyListeners();
    await _persistSetlists();
  }

  Future<void> reorderScoresInSetlist(
      String setlistId,
      int oldIndex,
      int newIndex,
      ) async {
    final idx = _setlists.indexWhere((s) => s.id == setlistId);
    if (idx == -1) return;

    final current = _setlists[idx];
    final updatedIds = List<String>.from(current.scoreIds);
    if (oldIndex < 0 || oldIndex >= updatedIds.length) return;

    var targetIndex = newIndex;
    if (targetIndex > oldIndex) {
      targetIndex -= 1;
    }
    targetIndex = targetIndex.clamp(0, updatedIds.length);

    final movedId = updatedIds.removeAt(oldIndex);
    updatedIds.insert(targetIndex, movedId);

    _setlists[idx] = current.copyWith(scoreIds: updatedIds);
    notifyListeners();
    await _persistSetlists();
  }

  Future<void> createCollection(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _hiddenCollections.remove(trimmed);
    if (!_customCollections.contains(trimmed)) {
      _customCollections.add(trimmed);
    }
    notifyListeners();
  }

  Future<void> renameCollection(String oldName, String newName) async {
    final trimmed = newName.trim();
    if (trimmed.isEmpty || trimmed == oldName) return;

    final customIdx = _customCollections.indexOf(oldName);
    if (customIdx != -1) {
      _customCollections[customIdx] = trimmed;
    } else if (!_customCollections.contains(trimmed)) {
      _customCollections.add(trimmed);
    }
    _hiddenCollections.remove(trimmed);

    for (var i = 0; i < _scores.length; i++) {
      if (_scores[i].collection == oldName) {
        final updated = _scores[i].copyWith(collection: trimmed);
        _scores[i] = updated;
        await _repository.saveScoreOverrides(updated.id, updated);
      }
    }
    notifyListeners();
  }

  Future<void> deleteCollection(String name) async {
    _customCollections.remove(name);
    _hiddenCollections.add(name);
    for (var i = 0; i < _scores.length; i++) {
      if (_scores[i].collection == name) {
        final updated = _scores[i].copyWith(collection: 'Unsorted');
        _scores[i] = updated;
        await _repository.saveScoreOverrides(updated.id, updated);
      }
    }
    notifyListeners();
  }

  Future<void> loadLibrary() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final deletedIds = await _repository.loadDeletedIds();
      final userScores = await _repository.loadUserScores();
      final baseScores = [
        ..._repository
            .getInitialScores()
            .where((s) => !deletedIds.contains(s.id)),
        ...userScores,
      ];
      final hydrated = <ScoreItem>[];
      for (final item in baseScores) {
        final savedAnns = await _repository.loadAnnotations(item.id);
        final savedMeta = await _repository.loadScoreOverrides(item.id);
        var updated = item;
        if (savedAnns != null) {
          updated = updated.copyWith(annotations: savedAnns);
        }
        if (savedMeta != null) {
          updated = updated.copyWith(
            title: savedMeta['title'] as String?,
            composer: savedMeta['composer'] as String?,
            artist: savedMeta['artist'] as String?,
            keySignature: savedMeta['keySignature'] as String?,
            timeSignature: savedMeta['timeSignature'] as String?,
            bpm: savedMeta['bpm'] as int?,
            genre: savedMeta['genre'] as String?,
            collection: savedMeta['collection'] as String?,
            difficulty: savedMeta['difficulty'] as String?,
            rating: savedMeta['rating'] as int?,
            cropMargins: savedMeta['cropMargins'] as bool?,
            keywords: savedMeta['keywords'] as String?,
            pageOrder: savedMeta['pageOrder'] != null
                ? List<int>.from(savedMeta['pageOrder'] as List)
                : null,
            bookmarks: savedMeta['bookmarks'] != null
                ? (savedMeta['bookmarks'] as List)
                    .map(
                      (b) => ScoreBookmark.fromJson(b as Map<String, dynamic>),
                    )
                    .toList()
                : null,
            audioFilePath: savedMeta['audioFilePath'] as String?,
          );
        }
        hydrated.add(updated);
      }
      _scores = hydrated;
      _setlists =
          await _repository.loadSetlists() ?? _repository.getDefaultSetlists();
      _proFeatures = _repository.getAllProFeatures();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Impossible de charger la bibliothèque de partitions : $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setGenreFilter(String genre) {
    _selectedGenre = genre;
    notifyListeners();
  }

  void setKeyFilter(String key) {
    _selectedKey = key;
    notifyListeners();
  }

  void setFileTypeFilter(String type) {
    _selectedFileType = type;
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedGenre = 'All';
    _selectedKey = 'All';
    _selectedFileType = 'All';
    notifyListeners();
  }

  void toggleThemeMode() {
    _isDarkTheme = !_isDarkTheme;
    notifyListeners();
  }

  Future<void> updateScore(ScoreItem updated) async {
    final idx = _scores.indexWhere((s) => s.id == updated.id);
    if (idx == -1) return;
    _scores[idx] = updated;
    notifyListeners();
    try {
      await _repository.saveScoreOverrides(updated.id, updated);
    } catch (e) {
      _error = 'Echec pour enregistrer les changements sur la partition : $e';
      notifyListeners();
    }
  }

  Future<void> saveScoreAnnotations(
    String scoreId,
    List<ScoreAnnotation> annotations,
  ) async {
    final idx = _scores.indexWhere((s) => s.id == scoreId);
    if (idx == -1) return;
    _scores[idx] = _scores[idx].copyWith(annotations: annotations);
    notifyListeners();
    try {
      await _repository.saveAnnotations(scoreId, annotations);
    } catch (e) {
      _error = 'Echec pour enregistrer les annotations : $e';
      notifyListeners();
    }
  }

  Future<void> createSetlist(String name, String venue) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final next = SetlistItem(
      id: 'set-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      venue: venue.trim().isEmpty ? 'Personal Rehearsal' : venue.trim(),
      dateLabel: 'Custom Setlist',
      scoreIds: _scores.isNotEmpty ? [_scores.first.id] : [],
    );
    _setlists = [next, ..._setlists];
    notifyListeners();
    await _persistSetlists();
  }

  Future<void> toggleScoreInSetlist(String setlistId, String scoreId) async {
    final idx = _setlists.indexWhere((s) => s.id == setlistId);
    if (idx == -1) return;
    final current = _setlists[idx];
    final updatedIds = List<String>.from(current.scoreIds);
    if (updatedIds.contains(scoreId)) {
      updatedIds.remove(scoreId);
    } else {
      updatedIds.add(scoreId);
    }
    _setlists[idx] = current.copyWith(scoreIds: updatedIds);
    notifyListeners();
    await _persistSetlists();
  }

  Future<void> createLeadSheet({
    required String title,
    required String composer,
    required String keySignature,
    required int bpm,
    required String genre,
    required String content,
  }) async {
    final item = _importer.createLeadSheet(
      title: title,
      composer: composer,
      keySignature: keySignature,
      bpm: bpm,
      genre: genre,
      content: content,
    );
    await _repository.addUserScore(item);
    _scores = [..._scores, item];
    notifyListeners();
  }

  Future<void> importFile({
    required String fileName,
    required Uint8List bytes,
  }) async {
    debugPrint('importFile: $fileName (${bytes.length} octets)');
    final item = _importer.fromFile(fileName: fileName, bytes: bytes);
    await _repository.addUserScore(item);
    _scores = [..._scores, item];
    notifyListeners();
  }

  Future<void> deleteScore(String id) async {
    await _repository.deleteScore(id);
    _scores = _scores.where((s) => s.id != id).toList();
    _setlists = [
      for (final s in _setlists)
        s.copyWith(scoreIds: s.scoreIds.where((e) => e != id).toList()),
    ];
    notifyListeners();
    await _persistSetlists();
  }

  Future<void> _persistSetlists() async {
    try {
      await _repository.saveSetlists(_setlists);
    } catch (e) {
      _error = 'Echec pour sauver la Liste : $e';
      notifyListeners();
    }
  }

  /// Exporter un ScoreItem avec ses notes/métadonnées dans un ZIP
  Future<Uri?> exportScoreWithNotes(
      ScoreItem score, {
        BackupService? backupService,
      }) async {
    final service = backupService ?? _backupService;
    final notesPayload = <String, dynamic>{
      'scoreId': score.id,
      'title': score.title,
      'subtitle': score.subtitle,
      'composer': score.composer,
      'artist': score.artist,
      'keySignature': score.keySignature,
      'timeSignature': score.timeSignature,
      'bpm': score.bpm,
      'genre': score.genre,
      'collection': score.collection,
      'difficulty': score.difficulty,
      'rating': score.rating,
      'totalSourcePages': score.totalSourcePages,
      'pageOrder': score.pageOrder,
      'cropMargins': score.cropMargins,
      'fileType': score.fileType.name,
      'keywords': score.keywords,
      'year': score.year,
      'bookmarks': score.bookmarks.map((b) => b.toJson()).toList(),
      'annotations': score.annotations.map((a) => a.toJson()).toList(),
    };

    final safeBaseName = _sanitizeFileName(score.title);
    final String fileName;
    final Uint8List fileBytes;

    if (score.imageBytes != null && score.imageBytes!.isNotEmpty) {
      final ext = score.fileType == ScoreFileType.pdf ? 'pdf' : 'png';
      fileName = '$safeBaseName.$ext';
      fileBytes = score.imageBytes!;
    } else if (score.chordProContent != null) {
      fileName = '$safeBaseName.cho';
      fileBytes = utf8.encode(score.chordProContent!);
    } else {
      fileName = '${safeBaseName}_notes.json';
      fileBytes = utf8.encode(jsonEncode(notesPayload));
    }

    return service.exportFileWithNotes(
      fileName: fileName,
      fileBytes: fileBytes,
      notesData: notesPayload,
      zipName: '${safeBaseName}_notes.zip',
    );
  }

  /// Sauvegarder tout au format ZIP
  Future<Uri?> backupAll([BackupService? backupService]) async {
    final service = backupService ?? _backupService;
    await _persistSetlists();
    final prefsData = await _repository.exportAllPreferencesData();
    return service.backupAllToZip(preferencesData: prefsData);
  }

  /// Restaurer tout depuis un ZIP et recharger l'état complet
  Future<bool> restoreAll([BackupService? backupService]) async {
    final service = backupService ?? _backupService;
    final extractedData = await service.pickAndExtractBackupZip();
    if (extractedData == null) return false;

    await _repository.restoreAllPreferencesData(
      extractedData,
      replaceExisting: true,
    );

    _customCollections.clear();
    _hiddenCollections.clear();
    await loadLibrary();
    return true;
  }

  String _sanitizeFileName(String input) {
    final cleaned = input.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return cleaned.isEmpty ? 'partition' : cleaned;
  }

  Future<MergeBackupResult?> mergeBackup({
    required bool overwriteDuplicates,
    BackupService? backupService,
  }) async {
    final service = backupService ?? _backupService;
    final extractedData = await service.pickAndExtractBackupZip();
    if (extractedData == null) return null;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _repository.mergeBackupData(
        extractedData,
        overwriteDuplicates: overwriteDuplicates,
      );
      await loadLibrary();
      return result;
    } catch (e) {
      _error = 'Impossible de fusionner la sauvegarde : $e';
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  /// Exporte une liste et toutes ses partitions dans une archive ZIP
  /// (compatible avec mergeBackup / mergeBackupData sur une autre tablette).
  Future<Uri?> exportSetlistWithScores(
      SetlistItem setlist, {
        BackupService? backupService,
      }) async {
    final service = backupService ?? _backupService;
    await _persistSetlists();

    final bundleData = await _repository.exportSetlistBundleData(
      setlist,
      _scores,
    );

    final safeName = _sanitizeFileName(setlist.name);
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;

    return service.backupAllToZip(
      preferencesData: bundleData,
      customZipName: '${safeName}_liste_$stamp.zip',
    );
  }
}
