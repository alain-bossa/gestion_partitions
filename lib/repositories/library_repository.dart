import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/score_models.dart';
import 'web_binary_store.dart';

class LibraryRepository {
  static const _userScoresKey = 'scorefolio_user_scores_v1';
  static const _deletedKey = 'scorefolio_deleted_v1';
  static const _imagePrefix = 'scorefolio_img_v1_';
  static const _setlistsKey = 'scorefolio_setlists_v1';
  static const _annotationsPrefix = 'scorefolio_ann_v1_';
  static const _metaPrefix = 'scorefolio_meta_v1_';

  final WebBinaryStore? _webStore = kIsWeb ? WebBinaryStore() : null;

  List<ScoreItem> getInitialScores() {
    return [];
  }

  List<SetlistItem> getDefaultSetlists() {
    return const [];
  }

  /// Exporte toutes les clés 'scorefolio_' de SharedPreferences dans une Map
  /// (et inclut les binaires IndexedDB sur le Web si nécessaire)
  Future<Map<String, dynamic>> exportAllPreferencesData() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    final backupData = <String, dynamic>{};

    for (final key in allKeys) {
      if (key.startsWith('scorefolio_')) {
        backupData[key] = prefs.get(key);
      }
    }

    if (kIsWeb && _webStore != null) {
      final rawScores = prefs.getString(_userScoresKey);
      if (rawScores != null) {
        final list = jsonDecode(rawScores) as List;
        for (final entry in list) {
          final map = entry as Map<String, dynamic>;
          final id = map['id'] as String?;
          if (id != null && !backupData.containsKey('$_imagePrefix$id')) {
            final bytes = await _webStore.readBytes('$_imagePrefix$id');
            if (bytes != null) {
              backupData['$_imagePrefix$id'] = base64Encode(bytes);
            }
          }
        }
      }
    }

    return backupData;
  }

  /// Restaure les données depuis une Map vers SharedPreferences
  /// (et vers IndexedDB sur le Web pour les binaires volumineux)
  Future<void> restoreAllPreferencesData(
      Map<String, dynamic> backupData, {
        bool replaceExisting = true,
      }) async {
    final prefs = await SharedPreferences.getInstance();

    if (replaceExisting) {
      final existingKeys = prefs
          .getKeys()
          .where((k) => k.startsWith('scorefolio_'))
          .toList();
      for (final key in existingKeys) {
        await prefs.remove(key);
      }
      if (kIsWeb && _webStore != null) {
        await _webStore.clearAll();
      }
    }

    for (final entry in backupData.entries) {
      final key = entry.key;
      final value = entry.value;

      if (kIsWeb &&
          _webStore != null &&
          key.startsWith(_imagePrefix) &&
          value is String) {
        try {
          await _webStore.writeBytes(key, base64Decode(value));
          continue;
        } catch (_) {
          // Repli vers SharedPreferences si le décodage échoue
        }
      }

      if (value is String) {
        await prefs.setString(key, value);
      } else if (value is int) {
        await prefs.setInt(key, value);
      } else if (value is double) {
        await prefs.setDouble(key, value);
      } else if (value is bool) {
        await prefs.setBool(key, value);
      } else if (value is List) {
        await prefs.setStringList(key, value.map((e) => e.toString()).toList());
      }
    }
  }

  List<ProFeatureEntry> getAllProFeatures() {
    return const [
      ProFeatureEntry(
        id: 'multi-mode-reader',
        title: 'Multi-Mode Score Reader',
        description:
        'Single page, two-page side-by-side spread, half-page turn, and continuous vertical scroll.',
        category: 'Reader & Stage',
        isBuilt: true,
        builtActionHint: 'Open any score to switch modes',
      ),
      ProFeatureEntry(
        id: 'annotations-stamps',
        title: 'Ink, Shapes & Musical Stamps',
        description:
        'Mark up scores with pen, highlighter, circles, rectangles, text notes, and dynamic stamps.',
        category: 'Markup & Editing',
        isBuilt: true,
        builtActionHint: 'Tap the pen icon inside any score',
      ),
      ProFeatureEntry(
        id: 'metronome-modes',
        title: 'Stage Metronome',
        description:
        'Pendulum, Beat Dots, and Screen Flash modes with tap tempo and acoustic click sound.',
        category: 'Practice Tools',
        isBuilt: true,
        builtActionHint: 'Tap the metronome icon inside any score',
      ),
      ProFeatureEntry(
        id: 'chordpro-transpose',
        title: 'ChordPro Live Transposition',
        description:
        'Transpose chord symbols up or down by semitones with smart sharp/flat spelling.',
        category: 'Practice Tools',
        isBuilt: true,
        builtActionHint: 'Open any ChordPro lead sheet',
      ),
      ProFeatureEntry(
        id: 'audio-ab-loop',
        title: 'A-B Loop Practice Player',
        description:
        'Floating audio practice bar with A-B section looping, speed control, and compact/wide sizes.',
        category: 'Practice Tools',
        isBuilt: true,
        builtActionHint: 'Tap the audio icon inside any score',
      ),
      ProFeatureEntry(
        id: 'page-order-crop',
        title: 'Custom Page Order & Crop',
        description:
        'Cut, duplicate, or reorder score pages non-destructively and trim excess white margins.',
        category: 'Reader & Stage',
        isBuilt: true,
        builtActionHint: 'Tap Pages inside the score reader',
      ),
      ProFeatureEntry(
        id: 'bluetooth-pedals',
        title: 'Bluetooth & USB Pedal Turns',
        description:
        'Hands-free page turns with two- and four-pedal foot controllers over Bluetooth or USB.',
        category: 'Hands-Free Hardware',
        isBuilt: true,
      ),
      ProFeatureEntry(
        id: 'face-gestures',
        title: 'Face-Gesture Page Turns',
        description:
        'Turn pages hands-free with subtle facial triggers such as an open mouth or smile.',
        category: 'Hands-Free Hardware',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'auto-scroll',
        title: 'Auto-Scrolling Score Flow',
        description:
        'Calibrated continuous vertical scroll timed to your piece duration and tempo.',
        category: 'Reader & Stage',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'smart-buttons',
        title: 'Smart Action Buttons',
        description:
        'Place programmable buttons directly on score pages to trigger jumps, audio, or tempo.',
        category: 'Markup & Editing',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'csv-songbook',
        title: 'CSV Songbook Index Import',
        description:
        'Import CSV index files to split large multi-hundred-page PDF songbooks into indexed songs.',
        category: 'Library & Sync',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'midi-usb',
        title: 'USB MIDI Device Triggers',
        description:
        'Send and receive MIDI program changes over USB to load songs or trigger stage actions.',
        category: 'Hands-Free Hardware',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'device-storage-link',
        title: 'Direct Device Storage Linking',
        description:
        'Link existing PDF, image, and ChordPro folders on tablet storage without duplicating files.',
        category: 'Library & Sync',
        isBuilt: false,
      ),
      ProFeatureEntry(
        id: 'pc-companion',
        title: 'Desktop Companion Sync',
        description:
        'Prepare metadata, crop pages, and sync setlists wirelessly with the PC companion app.',
        category: 'Library & Sync',
        isBuilt: false,
      ),
    ];
  }

  Future<List<SetlistItem>?> loadSetlists() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_setlistsKey);
    if (raw == null) return null;
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => SetlistItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSetlists(List<SetlistItem> setlists) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _setlistsKey,
      jsonEncode(setlists.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<ScoreAnnotation>?> loadAnnotations(String scoreId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_annotationsPrefix$scoreId');
    if (raw == null) return null;
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => ScoreAnnotation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAnnotations(
      String scoreId,
      List<ScoreAnnotation> annotations,
      ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_annotationsPrefix$scoreId',
      jsonEncode(annotations.map((e) => e.toJson()).toList()),
    );
  }

  Future<Map<String, dynamic>?> loadScoreOverrides(String scoreId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_metaPrefix$scoreId');
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> saveScoreOverrides(
      String scoreId,
      ScoreItem item,
      ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_metaPrefix$scoreId',
      jsonEncode({
        'title': item.title,
        'composer': item.composer,
        'artist': item.artist,
        'keySignature': item.keySignature,
        'timeSignature': item.timeSignature,
        'bpm': item.bpm,
        'genre': item.genre,
        'collection': item.collection,
        'difficulty': item.difficulty,
        'rating': item.rating,
        'pageOrder': item.pageOrder,
        'cropMargins': item.cropMargins,
        'keywords': item.keywords,
        'bookmarks': item.bookmarks.map((b) => b.toJson()).toList(),
        'audioFilePath': item.audioFilePath,
      }),
    );
  }

  Future<List<ScoreItem>> loadUserScores() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userScoresKey);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List;
    final result = <ScoreItem>[];
    for (final e in list) {
      final map = e as Map<String, dynamic>;
      final id = map['id'] as String;
      final imgKey = '$_imagePrefix$id';
      Uint8List? bytes;

      if (kIsWeb && _webStore != null) {
        bytes = await _webStore.readBytes(imgKey);
        // Repli ponctuel si une ancienne entrée existait dans SharedPreferences
        if (bytes == null) {
          final legacyBase64 = prefs.getString(imgKey);
          if (legacyBase64 != null) {
            bytes = base64Decode(legacyBase64);
          }
        }
      } else {
        final img = prefs.getString(imgKey);
        if (img != null) {
          bytes = base64Decode(img);
        }
      }

      result.add(_userScoreFromJson(map, bytes));
    }
    return result;
  }

  Future<void> addUserScore(ScoreItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final bytes = item.imageBytes;
    final imgKey = '$_imagePrefix${item.id}';

    if (bytes != null) {
      if (kIsWeb && _webStore != null) {
        await _webStore.writeBytes(imgKey, bytes);
      } else {
        await prefs.setString(imgKey, base64Encode(bytes));
      }
    }

    final raw = prefs.getString(_userScoresKey);
    final list =
    raw == null ? <dynamic>[] : List<dynamic>.from(jsonDecode(raw) as List);
    list.add(_userScoreToJson(item));
    await prefs.setString(_userScoresKey, jsonEncode(list));
  }

  Future<Set<String>> loadDeletedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_deletedKey) ?? <String>[]).toSet();
  }

  Future<void> deleteScore(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userScoresKey);
    if (raw != null) {
      final list = (jsonDecode(raw) as List)
          .where((e) => (e as Map<String, dynamic>)['id'] != id)
          .toList();
      await prefs.setString(_userScoresKey, jsonEncode(list));
    }
    final deleted = (prefs.getStringList(_deletedKey) ?? <String>[]).toSet()
      ..add(id);
    await prefs.setStringList(_deletedKey, deleted.toList());
    await prefs.remove('$_annotationsPrefix$id');
    await prefs.remove('$_metaPrefix$id');
    await prefs.remove('$_imagePrefix$id');
    if (kIsWeb && _webStore != null) {
      await _webStore.deleteBytes('$_imagePrefix$id');
    }
  }

  Map<String, dynamic> _userScoreToJson(ScoreItem s) {
    return {
      'id': s.id,
      'title': s.title,
      'subtitle': s.subtitle,
      'composer': s.composer,
      'artist': s.artist,
      'keySignature': s.keySignature,
      'timeSignature': s.timeSignature,
      'bpm': s.bpm,
      'genre': s.genre,
      'collection': s.collection,
      'difficulty': s.difficulty,
      'rating': s.rating,
      'totalSourcePages': s.totalSourcePages,
      'fileType': s.fileType.name,
      'artworkAsset': s.artworkAsset,
      'audioTrackTitle': s.audioTrackTitle,
      'audioDurationSec': s.audioDurationSec,
      'chordProContent': s.chordProContent,
      'sourceFolder': s.sourceFolder,
      'keywords': s.keywords,
      'year': s.year,
    };
  }

  ScoreItem _userScoreFromJson(Map<String, dynamic> m, Uint8List? imageBytes) {
    final pages = m['totalSourcePages'] as int;
    return ScoreItem(
      id: m['id'] as String,
      title: m['title'] as String,
      subtitle: m['subtitle'] as String,
      composer: m['composer'] as String,
      artist: m['artist'] as String,
      keySignature: m['keySignature'] as String,
      timeSignature: m['timeSignature'] as String,
      bpm: m['bpm'] as int,
      genre: m['genre'] as String,
      collection: m['collection'] as String,
      difficulty: m['difficulty'] as String,
      rating: m['rating'] as int,
      totalSourcePages: pages,
      pageOrder: List<int>.generate(pages, (i) => i),
      cropMargins: false,
      fileType: ScoreFileType.values.byName(m['fileType'] as String),
      artworkAsset: m['artworkAsset'] as String,
      audioTrackTitle: m['audioTrackTitle'] as String,
      audioDurationSec: m['audioDurationSec'] as int,
      chordProContent: m['chordProContent'] as String?,
      bookmarks: const [],
      linkPoints: const [],
      annotations: const [],
      sourceFolder: m['sourceFolder'] as String,
      keywords: m['keywords'] as String,
      year: m['year'] as int,
      imageBytes: imageBytes,
    );
  }

  /// Fusionne une sauvegarde extraite (ZIP) avec les données existantes
  /// sans vider la bibliothèque actuelle.
  Future<MergeBackupResult> mergeBackupData(
      Map<String, dynamic> backupData, {
        required bool overwriteDuplicates,
      }) async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Charger les partitions existantes (et leurs binaires)
    final existingScores = await loadUserScores();
    final existingById = <String, int>{
      for (var i = 0; i < existingScores.length; i++) existingScores[i].id: i,
    };

    String titleKey(ScoreItem s) =>
        '${s.title.trim().toLowerCase()}|${s.composer.trim().toLowerCase()}';

    final existingByTitle = <String, int>{
      for (var i = 0; i < existingScores.length; i++)
        titleKey(existingScores[i]): i,
    };

    // 2. Décoder les partitions présentes dans la sauvegarde ZIP
    final incomingScores = <ScoreItem>[];
    final rawIncomingScores = backupData[_userScoresKey];
    if (rawIncomingScores is String && rawIncomingScores.isNotEmpty) {
      final decodedList = jsonDecode(rawIncomingScores) as List;
      for (final entry in decodedList) {
        final map = entry as Map<String, dynamic>;
        final id = map['id'] as String;
        final imgKey = '$_imagePrefix$id';
        Uint8List? bytes;

        final rawImg = backupData[imgKey];
        if (rawImg is String && rawImg.isNotEmpty) {
          try {
            bytes = base64Decode(rawImg);
          } catch (_) {
            // Ignore si les octets ne sont pas un base64 valide
          }
        }
        incomingScores.add(_userScoreFromJson(map, bytes));
      }
    }

    // 3. Fusionner les partitions avec gestion des doublons
    var added = 0;
    var replaced = 0;
    var skipped = 0;

    final mergedScores = List<ScoreItem>.from(existingScores);

    Future<void> writeBinaryForScore(String scoreId, Uint8List? bytes) async {
      final imgKey = '$_imagePrefix$scoreId';
      if (bytes == null) return;
      if (kIsWeb && _webStore != null) {
        await _webStore.writeBytes(imgKey, bytes);
      } else {
        await prefs.setString(imgKey, base64Encode(bytes));
      }
    }

    for (final incoming in incomingScores) {
      final matchIdx =
          existingById[incoming.id] ?? existingByTitle[titleKey(incoming)];

      if (matchIdx != null) {
        if (!overwriteDuplicates) {
          skipped++;
          continue;
        }

        // Remplacer la partition existante tout en gardant son ID local si différent
        final existing = mergedScores[matchIdx];
        final targetId = existing.id;
        final replacedItem = ScoreItem(
          id: targetId,
          title: incoming.title,
          subtitle: incoming.subtitle,
          composer: incoming.composer,
          artist: incoming.artist,
          keySignature: incoming.keySignature,
          timeSignature: incoming.timeSignature,
          bpm: incoming.bpm,
          genre: incoming.genre,
          collection: incoming.collection,
          difficulty: incoming.difficulty,
          rating: incoming.rating,
          totalSourcePages: incoming.totalSourcePages,
          pageOrder: incoming.pageOrder,
          cropMargins: incoming.cropMargins,
          fileType: incoming.fileType,
          artworkAsset: incoming.artworkAsset,
          audioFilePath: incoming.audioFilePath,
          audioTrackTitle: incoming.audioTrackTitle,
          audioDurationSec: incoming.audioDurationSec,
          chordProContent: incoming.chordProContent,
          bookmarks: incoming.bookmarks,
          linkPoints: incoming.linkPoints,
          annotations: incoming.annotations,
          sourceFolder: incoming.sourceFolder,
          keywords: incoming.keywords,
          year: incoming.year,
          imageBytes: incoming.imageBytes ?? existing.imageBytes,
        );

        mergedScores[matchIdx] = replacedItem;
        await writeBinaryForScore(targetId, replacedItem.imageBytes);

        // Copier métadonnées et annotations éventuelles présentes dans le ZIP
        final incomingMeta = backupData['$_metaPrefix${incoming.id}'];
        if (incomingMeta is String) {
          await prefs.setString('$_metaPrefix$targetId', incomingMeta);
        }
        final incomingAnns = backupData['$_annotationsPrefix${incoming.id}'];
        if (incomingAnns is String) {
          await prefs.setString('$_annotationsPrefix$targetId', incomingAnns);
        }

        // Retirer targetId de la liste des supprimés si nécessaire
        final deleted = (prefs.getStringList(_deletedKey) ?? <String>[]).toSet()
          ..remove(targetId);
        await prefs.setStringList(_deletedKey, deleted.toList());

        replaced++;
      } else {
        mergedScores.add(incoming);
        final newIdx = mergedScores.length - 1;
        existingById[incoming.id] = newIdx;
        existingByTitle[titleKey(incoming)] = newIdx;

        await writeBinaryForScore(incoming.id, incoming.imageBytes);

        final incomingMeta = backupData['$_metaPrefix${incoming.id}'];
        if (incomingMeta is String) {
          await prefs.setString('$_metaPrefix${incoming.id}', incomingMeta);
        }
        final incomingAnns = backupData['$_annotationsPrefix${incoming.id}'];
        if (incomingAnns is String) {
          await prefs.setString('$_annotationsPrefix${incoming.id}', incomingAnns);
        }

        final deleted = (prefs.getStringList(_deletedKey) ?? <String>[]).toSet()
          ..remove(incoming.id);
        await prefs.setStringList(_deletedKey, deleted.toList());

        added++;
      }
    }

    // Enregistrer la liste fusionnée des partitions utilisateur
    await prefs.setString(
      _userScoresKey,
      jsonEncode(mergedScores.map(_userScoreToJson).toList()),
    );

    // 4. Fusionner les listes (SetlistItem) sans perdre celles existantes
    final currentSetlists = await loadSetlists() ?? <SetlistItem>[];
    final mergedSetlists = List<SetlistItem>.from(currentSetlists);
    final rawIncomingSetlists = backupData[_setlistsKey];
    if (rawIncomingSetlists is String && rawIncomingSetlists.isNotEmpty) {
      final decodedSetlists = jsonDecode(rawIncomingSetlists) as List;
      for (final entry in decodedSetlists) {
        final incomingSet = SetlistItem.fromJson(entry as Map<String, dynamic>);
        final setIdx = mergedSetlists.indexWhere(
              (s) =>
          s.id == incomingSet.id ||
              s.name.trim().toLowerCase() == incomingSet.name.trim().toLowerCase(),
        );
        if (setIdx == -1) {
          mergedSetlists.add(incomingSet);
        } else {
          final existingSet = mergedSetlists[setIdx];
          final combinedIds = <String>{
            ...existingSet.scoreIds,
            ...incomingSet.scoreIds,
          }.toList();
          mergedSetlists[setIdx] = existingSet.copyWith(scoreIds: combinedIds);
        }
      }
    }

    await prefs.setString(
      _setlistsKey,
      jsonEncode(mergedSetlists.map((e) => e.toJson()).toList()),
    );

    return MergeBackupResult(
      added: added,
      replaced: replaced,
      skipped: skipped,
    );
  }

  /// Prépare les données d'une liste + toutes ses partitions pour un export ZIP.
  Future exportSetlistBundleData(
      SetlistItem setlist,
      List<ScoreItem> allLoadedScores,
      ) async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Retrouver les partitions de la liste en respectant l'ordre de scoreIds
    final scoreById = <String, ScoreItem>{
      for (final s in allLoadedScores) s.id: s,
    };
    final includedScores = <ScoreItem>[];
    final seenIds = <String>{};

    for (final id in setlist.scoreIds) {
      if (seenIds.add(id)) {
        final found = scoreById[id];
        if (found != null) {
          includedScores.add(found);
        }
      }
    }

    // 2. Construire la charge utile compatible avec scorefolio_ / mergeBackupData
    final bundle = <String, dynamic>{
      'bundleType': 'scorefolio_setlist_v1',
      'exportedAt': DateTime.now().toIso8601String(),
      _setlistsKey: jsonEncode([setlist.toJson()]),
      _userScoresKey: jsonEncode(includedScores.map(_userScoreToJson).toList()),
    };

    for (final score in includedScores) {
      final id = score.id;

      // Binaires : en mémoire, sinon IndexedDB (Web) ou SharedPreferences
      Uint8List? bytes = score.imageBytes;
      if (bytes == null && kIsWeb && _webStore != null) {
        bytes = await _webStore.readBytes('$_imagePrefix$id');
      }
      if (bytes == null) {
        final legacyBase64 = prefs.getString('$_imagePrefix$id');
        if (legacyBase64 != null) {
          bytes = base64Decode(legacyBase64);
        }
      }
      if (bytes != null && bytes.isNotEmpty) {
        bundle['$_imagePrefix$id'] = base64Encode(bytes);
      }

      // Métadonnées / signets / ordre des pages
      final savedMeta = prefs.getString('$_metaPrefix$id');
      if (savedMeta != null) {
        bundle['$_metaPrefix$id'] = savedMeta;
      } else {
        bundle['$_metaPrefix$id'] = jsonEncode({
          'title': score.title,
          'composer': score.composer,
          'artist': score.artist,
          'keySignature': score.keySignature,
          'timeSignature': score.timeSignature,
          'bpm': score.bpm,
          'genre': score.genre,
          'collection': score.collection,
          'difficulty': score.difficulty,
          'rating': score.rating,
          'pageOrder': score.pageOrder,
          'cropMargins': score.cropMargins,
          'keywords': score.keywords,
          'bookmarks': score.bookmarks.map((b) => b.toJson()).toList(),
        });
      }

      // Annotations
      final savedAnns = prefs.getString('$_annotationsPrefix$id');
      if (savedAnns != null) {
        bundle['$_annotationsPrefix$id'] = savedAnns;
      } else if (score.annotations.isNotEmpty) {
        bundle['$_annotationsPrefix$id'] = jsonEncode(
          score.annotations.map((a) => a.toJson()).toList(),
        );
      }
    }

    return bundle;
  }
}


class MergeBackupResult {
  final int added;
  final int replaced;
  final int skipped;

  const MergeBackupResult({
    required this.added,
    required this.replaced,
    required this.skipped,
  });
}

