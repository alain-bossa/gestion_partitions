class ChordSegment {
  final String chord;
  final String lyric;

  const ChordSegment({required this.chord, required this.lyric});
}

class ChordProLine {
  final String? sectionLabel;
  final List<ChordSegment> segments;

  const ChordProLine({this.sectionLabel, required this.segments});
}

class ChordTransposer {
  static const _sharpScale = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B',
  ];
  static const _flatScale = [
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B',
  ];

  static const _noteToIndex = <String, int>{
    'C': 0,
    'B#': 0,
    'C#': 1,
    'Db': 1,
    'D': 2,
    'D#': 3,
    'Eb': 3,
    'E': 4,
    'Fb': 4,
    'F': 5,
    'E#': 5,
    'F#': 6,
    'Gb': 6,
    'G': 7,
    'G#': 8,
    'Ab': 8,
    'A': 9,
    'A#': 10,
    'Bb': 10,
    'B': 11,
    'Cb': 11,
  };

  static String transposeKey(String key, int semitones) {
    if (semitones == 0) return key;
    final clean = key.trim();
    final isMinor = clean.endsWith('m') && !clean.endsWith('dim');
    final root = isMinor ? clean.substring(0, clean.length - 1) : clean;
    final transposedRoot = _shiftRoot(root, semitones);
    return isMinor ? '${transposedRoot}m' : transposedRoot;
  }

  static String transposeChord(String chord, int semitones) {
    if (semitones == 0 || chord.isEmpty) return chord;
    if (chord.contains('/')) {
      final parts = chord.split('/');
      if (parts.length == 2) {
        return '${transposeChord(parts[0], semitones)}/${transposeChord(parts[1], semitones)}';
      }
    }
    final match = RegExp(r'^([A-G][#b]?)(.*)$').firstMatch(chord.trim());
    if (match == null) return chord;
    final root = match.group(1)!;
    final suffix = match.group(2)!;
    return '${_shiftRoot(root, semitones)}$suffix';
  }

  static String _shiftRoot(String root, int semitones) {
    final idx = _noteToIndex[root];
    if (idx == null) return root;
    final target = ((idx + semitones) % 12 + 12) % 12;
    final preferFlats =
        root.contains('b') || target == 5 || target == 10 || target == 3;
    return preferFlats ? _flatScale[target] : _sharpScale[target];
  }

  static List<ChordProLine> parse(String raw, {int semitones = 0}) {
    final lines = raw.split('\n');
    final parsed = <ChordProLine>[];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        parsed.add(const ChordProLine(segments: []));
        continue;
      }
      final directiveMatch = RegExp(r'^\{(\w+):\s*(.+)\}$').firstMatch(trimmed);
      if (directiveMatch != null) {
        final key = directiveMatch.group(1)!.toLowerCase();
        final value = directiveMatch.group(2)!.trim();
        if (key == 'comment' || key == 'c' || key == 'section') {
          parsed.add(ChordProLine(sectionLabel: value, segments: const []));
        }
        continue;
      }
      if (!trimmed.contains('[')) {
        parsed.add(
          ChordProLine(segments: [ChordSegment(chord: '', lyric: trimmed)]),
        );
        continue;
      }

      final segments = <ChordSegment>[];
      final regex = RegExp(r'\[([^\]]+)\]([^\[]*)');
      final firstBracket = trimmed.indexOf('[');
      if (firstBracket > 0) {
        segments.add(
          ChordSegment(
            chord: '',
            lyric: trimmed.substring(0, firstBracket),
          ),
        );
      }
      for (final match in regex.allMatches(trimmed)) {
        final rawChord = match.group(1) ?? '';
        final lyric = match.group(2) ?? '';
        segments.add(
          ChordSegment(
            chord: transposeChord(rawChord, semitones),
            lyric: lyric,
          ),
        );
      }
      parsed.add(ChordProLine(segments: segments));
    }
    return parsed;
  }
}
