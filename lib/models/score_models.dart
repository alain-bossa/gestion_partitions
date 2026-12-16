import 'dart:typed_data';

enum ScoreFileType { pdf, chordPro, image, text }

enum ReadingMode {
  singlePage,
  twoPageSideBySide,
  halfPageTurn,
  verticalScroll,
}

enum AnnotationTool {
  pan,
  pen,
  highlighter,
  circle,
  rectangle,
  stamp,
  textNote,
}

enum MetronomeDisplayMode { pendulum, beatDots, screenFlash }

class ScorePoint {
  final double x;
  final double y;

  const ScorePoint(this.x, this.y);

  Map<String, dynamic> toJson() => {'x': x, 'y': y};

  factory ScorePoint.fromJson(Map<String, dynamic> json) => ScorePoint(
    (json['x'] as num).toDouble(),
    (json['y'] as num).toDouble(),
  );
}

class ScoreAnnotation {
  final String id;
  final int pageIndex;
  final AnnotationTool tool;
  final List<ScorePoint> points;
  final int colorIndex;
  final double strokeWidth;
  final double opacity;
  final String? label;

  const ScoreAnnotation({
    required this.id,
    required this.pageIndex,
    required this.tool,
    required this.points,
    required this.colorIndex,
    required this.strokeWidth,
    required this.opacity,
    this.label,
  });

  ScoreAnnotation copyWith({
    String? id,
    int? pageIndex,
    AnnotationTool? tool,
    List<ScorePoint>? points,
    int? colorIndex,
    double? strokeWidth,
    double? opacity,
    String? label,
  }) {
    return ScoreAnnotation(
      id: id ?? this.id,
      pageIndex: pageIndex ?? this.pageIndex,
      tool: tool ?? this.tool,
      points: points ?? this.points,
      colorIndex: colorIndex ?? this.colorIndex,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      opacity: opacity ?? this.opacity,
      label: label ?? this.label,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pageIndex': pageIndex,
    'tool': tool.name,
    'points': points.map((p) => p.toJson()).toList(),
    'colorIndex': colorIndex,
    'strokeWidth': strokeWidth,
    'opacity': opacity,
    'label': label,
  };

  factory ScoreAnnotation.fromJson(Map<String, dynamic> json) => ScoreAnnotation(
    id: json['id'] as String,
    pageIndex: json['pageIndex'] as int,
    tool: AnnotationTool.values.byName(json['tool'] as String),
    points: (json['points'] as List)
        .map((e) => ScorePoint.fromJson(e as Map<String, dynamic>))
        .toList(),
    colorIndex: json['colorIndex'] as int,
    strokeWidth: (json['strokeWidth'] as num).toDouble(),
    opacity: (json['opacity'] as num).toDouble(),
    label: json['label'] as String?,
  );
}

class ScoreBookmark {
  final String id;
  final String label;
  final int pageIndex;

  const ScoreBookmark({
    required this.id,
    required this.label,
    required this.pageIndex,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'pageIndex': pageIndex,
  };

  factory ScoreBookmark.fromJson(Map<String, dynamic> json) => ScoreBookmark(
    id: json['id'] as String,
    label: json['label'] as String,
    pageIndex: json['pageIndex'] as int,
  );
}

class ScoreLinkPoint {
  final String id;
  final String label;
  final int fromPage;
  final int toPage;
  final double normalizedX;
  final double normalizedY;

  const ScoreLinkPoint({
    required this.id,
    required this.label,
    required this.fromPage,
    required this.toPage,
    required this.normalizedX,
    required this.normalizedY,
  });
}

class ScoreItem {
  final String id;
  final String title;
  final String subtitle;
  final String composer;
  final String artist;
  final String keySignature;
  final String timeSignature;
  final int bpm;
  final String genre;
  final String collection;
  final String difficulty;
  final int rating;
  final int totalSourcePages;
  final List<int> pageOrder;
  final bool cropMargins;
  final ScoreFileType fileType;
  final String artworkAsset;
  final String? audioFilePath;
  final String audioTrackTitle;
  final int audioDurationSec;
  final String? chordProContent;
  final List<ScoreBookmark> bookmarks;
  final List<ScoreLinkPoint> linkPoints;
  final List<ScoreAnnotation> annotations;
  final String sourceFolder;
  final String keywords;
  final int year;
  final Uint8List? imageBytes;

  const ScoreItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.composer,
    required this.artist,
    required this.keySignature,
    required this.timeSignature,
    required this.bpm,
    required this.genre,
    required this.collection,
    required this.difficulty,
    required this.rating,
    required this.totalSourcePages,
    required this.pageOrder,
    required this.cropMargins,
    required this.fileType,
    required this.artworkAsset,
    this.audioFilePath,
    required this.audioTrackTitle,
    required this.audioDurationSec,
    this.chordProContent,
    required this.bookmarks,
    required this.linkPoints,
    required this.annotations,
    required this.sourceFolder,
    required this.keywords,
    required this.year,
    this.imageBytes,
  });

  ScoreItem copyWith({
    String? title,
    String? subtitle,
    String? composer,
    String? artist,
    String? keySignature,
    String? timeSignature,
    int? bpm,
    String? genre,
    String? collection,
    String? difficulty,
    int? rating,
    List<int>? pageOrder,
    bool? cropMargins,
    String? audioFilePath,
    bool clearAudioFilePath = false,
    String? audioTrackTitle,
    int? audioDurationSec,
    List<ScoreBookmark>? bookmarks,
    List<ScoreAnnotation>? annotations,
    String? sourceFolder,
    String? keywords,
  }) {
    return ScoreItem(
      id: id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      composer: composer ?? this.composer,
      artist: artist ?? this.artist,
      keySignature: keySignature ?? this.keySignature,
      timeSignature: timeSignature ?? this.timeSignature,
      bpm: bpm ?? this.bpm,
      genre: genre ?? this.genre,
      collection: collection ?? this.collection,
      difficulty: difficulty ?? this.difficulty,
      rating: rating ?? this.rating,
      totalSourcePages: totalSourcePages,
      pageOrder: pageOrder ?? this.pageOrder,
      cropMargins: cropMargins ?? this.cropMargins,
      fileType: fileType,
      artworkAsset: artworkAsset,
      audioFilePath: clearAudioFilePath
          ? null
          : (audioFilePath ?? this.audioFilePath),
      audioTrackTitle: audioTrackTitle ?? this.audioTrackTitle,
      audioDurationSec: audioDurationSec ?? this.audioDurationSec,
      chordProContent: chordProContent,
      bookmarks: bookmarks ?? this.bookmarks,
      linkPoints: linkPoints,
      annotations: annotations ?? this.annotations,
      sourceFolder: sourceFolder ?? this.sourceFolder,
      keywords: keywords ?? this.keywords,
      year: year,
      imageBytes: imageBytes,
    );
  }
}

class SetlistItem {
  final String id;
  final String name;
  final String venue;
  final String dateLabel;
  final List<String> scoreIds;

  const SetlistItem({
    required this.id,
    required this.name,
    required this.venue,
    required this.dateLabel,
    required this.scoreIds,
  });

  SetlistItem copyWith({
    String? name,
    String? venue,
    String? dateLabel,
    List<String>? scoreIds,
  }) {
    return SetlistItem(
      id: id,
      name: name ?? this.name,
      venue: venue ?? this.venue,
      dateLabel: dateLabel ?? this.dateLabel,
      scoreIds: scoreIds ?? this.scoreIds,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'venue': venue,
    'dateLabel': dateLabel,
    'scoreIds': scoreIds,
  };

  factory SetlistItem.fromJson(Map<String, dynamic> json) => SetlistItem(
    id: json['id'] as String,
    name: json['name'] as String,
    venue: json['venue'] as String,
    dateLabel: json['dateLabel'] as String,
    scoreIds: List<String>.from(json['scoreIds'] as List),
  );
}

class ProFeatureEntry {
  final String id;
  final String title;
  final String description;
  final String category;
  final bool isBuilt;
  final String? builtActionHint;

  const ProFeatureEntry({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.isBuilt,
    this.builtActionHint,
  });
}