import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/score_models.dart';
import '../services/metronome_service.dart';
import '../services/sound_service.dart';
import 'library_provider.dart';

class ReaderProvider extends ChangeNotifier {
  final LibraryProvider _library;
  final String scoreId;
  final List<String>? _setlistScoreIds;
  int _setlistIndex = 0;

  late ScoreItem _score;
  ReadingMode _readingMode = ReadingMode.singlePage;
  int _currentPageIndex = 0;
  bool _isHalfPageLower = false;

  bool _annotationMode = false;
  AnnotationTool _activeTool = AnnotationTool.pen;
  int _activeColorIndex = 0;
  double _strokeWidth = 3.5;
  double _strokeOpacity = 0.9;
  String _activeStamp = 'f';
  final List<List<ScoreAnnotation>> _undoStack = [];
  final List<List<ScoreAnnotation>> _redoStack = [];

  int _transposeSemitones = 0;
  double _chordFontScale = 1.0;

  bool _metronomePanelOpen = false;
  bool _metronomeRunning = false;
  int _bpm = 120;
  int _beatsPerBar = 4;
  int _currentBeat = 0;
  bool _flashBeat = false;
  MetronomeDisplayMode _metronomeMode = MetronomeDisplayMode.pendulum;
  late final MetronomeService _metronome;

  bool _audioPanelOpen = false;
  bool _audioCompact = false;
  bool _audioPlaying = false;
  double _audioPositionSec = 0;
  double _playbackSpeed = 1.0;
  bool _abLoopEnabled = false;
  double _loopStartSec = 12;
  double _loopEndSec = 48;
  Timer? _audioTimer;

  bool _soundReady = SoundService.instance.ready.value;
  String? _soundError = SoundService.instance.error.value;
  bool _muted = SoundService.instance.isMuted;

  ReaderProvider({
    required LibraryProvider library,
    required this.scoreId,
    List<String>? setlistScoreIds,
    int? initialSetlistIndex,
  })  : _library = library,
        _setlistScoreIds = setlistScoreIds {
    if (_setlistScoreIds != null && _setlistScoreIds.isNotEmpty) {
      final idx = initialSetlistIndex ??
          _setlistScoreIds.indexWhere((id) => id == scoreId);
      _setlistIndex = idx >= 0 ? idx : 0;
      final targetId = _setlistScoreIds[_setlistIndex];
      _score = _library.findById(targetId) ??
          _library.findById(scoreId) ??
          _library.scores.first;
    } else {
      _score = _library.findById(scoreId) ?? _library.scores.first;
    }
    _applyScoreDefaults(_score);
    _metronome = MetronomeService(_handleMetronomeTick);
    SoundService.instance.ready.addListener(_onSoundChanged);
    SoundService.instance.error.addListener(_onSoundChanged);
    unawaited(_syncPracticeTrackForCurrentScore());
  }

  ScoreItem get score => _score;
  ReadingMode get readingMode => _readingMode;
  int get currentPageIndex => _currentPageIndex;
  bool get isHalfPageLower => _isHalfPageLower;
  int get effectivePageCount => _score.pageOrder.length;

  bool get hasSetlist =>
      _setlistScoreIds != null && _setlistScoreIds.length > 1;
  int get setlistIndex => _setlistIndex;
  int get setlistLength => _setlistScoreIds?.length ?? 0;

  bool get annotationMode => _annotationMode;
  AnnotationTool get activeTool => _activeTool;
  int get activeColorIndex => _activeColorIndex;
  double get strokeWidth => _strokeWidth;
  double get strokeOpacity => _strokeOpacity;
  String get activeStamp => _activeStamp;
  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  int get transposeSemitones => _transposeSemitones;
  double get chordFontScale => _chordFontScale;

  bool get metronomePanelOpen => _metronomePanelOpen;
  bool get metronomeRunning => _metronomeRunning;
  int get bpm => _bpm;
  int get beatsPerBar => _beatsPerBar;
  int get currentBeat => _currentBeat;
  bool get flashBeat => _flashBeat;
  MetronomeDisplayMode get metronomeMode => _metronomeMode;

  bool get audioPanelOpen => _audioPanelOpen;
  bool get audioCompact => _audioCompact;
  bool get audioPlaying => _audioPlaying;
  double get audioPositionSec => _audioPositionSec;
  double get playbackSpeed => _playbackSpeed;
  bool get abLoopEnabled => _abLoopEnabled;
  double get loopStartSec => _loopStartSec;
  double get loopEndSec => _loopEndSec;

  bool get soundReady => _soundReady;
  String? get soundError => _soundError;
  bool get isMuted => _muted;

  void _applyScoreDefaults(ScoreItem item) {
    _bpm = item.bpm;
    _beatsPerBar = _parseBeatsPerBar(item.timeSignature);
    _audioPositionSec = 0;
    _loopStartSec = 0;
    _loopEndSec = (item.audioDurationSec * 0.35).clamp(
      4,
      item.audioDurationSec > 0 ? item.audioDurationSec.toDouble() : 90,
    );
    _undoStack.clear();
    _redoStack.clear();
  }

  Future<void> _syncPracticeTrackForCurrentScore() async {
    await SoundService.instance.start();
    //Une fois audioFilePath ajouté sur ScoreItem et preparePracticeTrack sur SoundService :
    await SoundService.instance.preparePracticeTrack(
      scoreId: _score.id,
      filePath: _score.audioFilePath,
    );
  }

  void _stopPracticePlayback() {
    if (_audioPlaying) {
      _audioPlaying = false;
      _audioTimer?.cancel();
      SoundService.instance.stopLoop('practice');
    }
  }

  bool _loadSetlistScoreAt(int targetIndex, {required bool openLastPage}) {
    final ids = _setlistScoreIds;
    if (ids == null || targetIndex < 0 || targetIndex >= ids.length) {
      return false;
    }
    final nextScore = _library.findById(ids[targetIndex]);
    if (nextScore == null) return false;

    _stopPracticePlayback();
    _setlistIndex = targetIndex;
    _score = nextScore;
    _isHalfPageLower = false;
    _currentPageIndex = openLastPage && nextScore.pageOrder.isNotEmpty
        ? nextScore.pageOrder.length - 1
        : 0;
    _applyScoreDefaults(nextScore);
    notifyListeners();
    unawaited(_syncPracticeTrackForCurrentScore());
    return true;
  }

  void _onSoundChanged() {
    _soundReady = SoundService.instance.ready.value;
    _soundError = SoundService.instance.error.value;
    notifyListeners();
  }

  Future<void> ensureSoundReady() async {
    await SoundService.instance.start();
  }

  void toggleMute() {
    _muted = !_muted;
    SoundService.instance.setMuted(_muted);
    notifyListeners();
  }

  void setReadingMode(ReadingMode mode) {
    _readingMode = mode;
    _isHalfPageLower = false;
    notifyListeners();
  }

  void nextPage() {
    if (_readingMode == ReadingMode.halfPageTurn && !_isHalfPageLower) {
      SoundService.instance.play('turn', volume: 0.28);
      _isHalfPageLower = true;
      notifyListeners();
      return;
    }
    final step = _readingMode == ReadingMode.twoPageSideBySide ? 2 : 1;
    if (_currentPageIndex + step < effectivePageCount) {
      SoundService.instance.play('turn', volume: 0.28);
      _currentPageIndex += step;
      _isHalfPageLower = false;
      notifyListeners();
    } else if (_readingMode == ReadingMode.twoPageSideBySide &&
        _currentPageIndex + 1 < effectivePageCount) {
      SoundService.instance.play('turn', volume: 0.28);
      _currentPageIndex += 1;
      notifyListeners();
    } else if (_loadSetlistScoreAt(_setlistIndex + 1, openLastPage: false)) {
      SoundService.instance.play('turn', volume: 0.28);
    }
  }

  void previousPage() {
    if (_readingMode == ReadingMode.halfPageTurn && _isHalfPageLower) {
      SoundService.instance.play('turn', volume: 0.28);
      _isHalfPageLower = false;
      notifyListeners();
      return;
    }
    final step = _readingMode == ReadingMode.twoPageSideBySide ? 2 : 1;
    if (_currentPageIndex - step >= 0) {
      SoundService.instance.play('turn', volume: 0.28);
      _currentPageIndex -= step;
      _isHalfPageLower = false;
      notifyListeners();
    } else if (_currentPageIndex > 0) {
      SoundService.instance.play('turn', volume: 0.28);
      _currentPageIndex = 0;
      _isHalfPageLower = false;
      notifyListeners();
    } else if (_loadSetlistScoreAt(_setlistIndex - 1, openLastPage: true)) {
      SoundService.instance.play('turn', volume: 0.28);
    }
  }

  void jumpToPage(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= effectivePageCount) return;
    _currentPageIndex = pageIndex;
    _isHalfPageLower = false;
    SoundService.instance.play('turn', volume: 0.28);
    notifyListeners();
  }

  void toggleMarginCrop() {
    _score = _score.copyWith(cropMargins: !_score.cropMargins);
    _library.updateScore(_score);
    notifyListeners();
  }

  Future<void> updatePageOrder(List<int> newOrder) async {
    if (newOrder.isEmpty) return;
    _score = _score.copyWith(pageOrder: newOrder);
    if (_currentPageIndex >= newOrder.length) {
      _currentPageIndex = newOrder.length - 1;
    }
    await _library.updateScore(_score);
    notifyListeners();
  }

  Future<void> addBookmark(String label) async {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    final next = [
      ..._score.bookmarks,
      ScoreBookmark(
        id: 'bm-${DateTime.now().millisecondsSinceEpoch}',
        label: trimmed,
        pageIndex: _currentPageIndex,
      ),
    ];
    _score = _score.copyWith(bookmarks: next);
    await _library.updateScore(_score);
    notifyListeners();
  }

  void toggleAnnotationMode() {
    _annotationMode = !_annotationMode;
    notifyListeners();
  }

  void setActiveTool(AnnotationTool tool) {
    _activeTool = tool;
    notifyListeners();
  }

  void setActiveColorIndex(int idx) {
    _activeColorIndex = idx;
    notifyListeners();
  }

  void setStrokeWidth(double width) {
    _strokeWidth = width;
    notifyListeners();
  }

  void setStrokeOpacity(double opacity) {
    _strokeOpacity = opacity;
    notifyListeners();
  }

  void setActiveStamp(String stamp) {
    _activeStamp = stamp;
    notifyListeners();
  }

  void addAnnotation(ScoreAnnotation annotation) {
    _undoStack.add(List<ScoreAnnotation>.from(_score.annotations));
    _redoStack.clear();
    final updated = [..._score.annotations, annotation];
    _score = _score.copyWith(annotations: updated);
    _library.saveScoreAnnotations(_score.id, updated);
    notifyListeners();
  }

  void undoAnnotation() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(List<ScoreAnnotation>.from(_score.annotations));
    final prev = _undoStack.removeLast();
    _score = _score.copyWith(annotations: prev);
    _library.saveScoreAnnotations(_score.id, prev);
    notifyListeners();
  }

  void redoAnnotation() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(List<ScoreAnnotation>.from(_score.annotations));
    final next = _redoStack.removeLast();
    _score = _score.copyWith(annotations: next);
    _library.saveScoreAnnotations(_score.id, next);
    notifyListeners();
  }

  void clearPageAnnotations() {
    _undoStack.add(List<ScoreAnnotation>.from(_score.annotations));
    _redoStack.clear();
    final remaining = _score.annotations
        .where((a) => a.pageIndex != _currentPageIndex)
        .toList();
    _score = _score.copyWith(annotations: remaining);
    _library.saveScoreAnnotations(_score.id, remaining);
    notifyListeners();
  }

  void shiftTranspose(int delta) {
    _transposeSemitones = (_transposeSemitones + delta).clamp(-11, 11);
    notifyListeners();
  }

  void resetTranspose() {
    _transposeSemitones = 0;
    notifyListeners();
  }

  void adjustChordFontScale(double scale) {
    _chordFontScale = scale.clamp(0.85, 1.45);
    notifyListeners();
  }

  void toggleMetronomePanel() {
    _metronomePanelOpen = !_metronomePanelOpen;
    notifyListeners();
  }

  void setMetronomeMode(MetronomeDisplayMode mode) {
    _metronomeMode = mode;
    notifyListeners();
  }

  void setBeatsPerBar(int beats) {
    _beatsPerBar = beats;
    _currentBeat = 0;
    notifyListeners();
  }

  void setBpm(int newBpm) {
    _bpm = newBpm.clamp(30, 300);
    _metronome.setBpm(_bpm);
    notifyListeners();
  }

  Future<void> tapTempo() async {
    await ensureSoundReady();
    final detected = _metronome.recordTapTempo(
      DateTime.now().millisecondsSinceEpoch,
    );
    if (detected != null) {
      setBpm(detected);
    }
    HapticFeedback.selectionClick();
  }

  Future<void> toggleMetronome() async {
    if (_metronomeRunning) {
      _metronome.stop();
      _metronomeRunning = false;
      _flashBeat = false;
      SoundService.instance.keepDeviceOpen(false);
      notifyListeners();
      return;
    }
    await ensureSoundReady();
    SoundService.instance.keepDeviceOpen(true);
    _metronomeRunning = true;
    _currentBeat = 0;
    _metronome.start(_bpm);
    notifyListeners();
  }

  void _handleMetronomeTick(int beat, Duration at) {
    final beatInBar = beat % _beatsPerBar;
    _currentBeat = beatInBar;
    _flashBeat = true;
    SoundService.instance.playOnBeat(
      beatInBar == 0 ? 'accent' : 'tick',
      at,
      volume: beatInBar == 0 ? 0.7 : 0.48,
    );
    if (beatInBar == 0) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 90), () {
      if (_flashBeat) {
        _flashBeat = false;
        notifyListeners();
      }
    });
  }

  void toggleAudioPanel() {
    _audioPanelOpen = !_audioPanelOpen;
    notifyListeners();
  }

  void toggleAudioSize() {
    _audioCompact = !_audioCompact;
    notifyListeners();
  }

  Future<void> toggleAudioPlay() async {
    if (_audioPlaying) {
      _stopPracticePlayback();
      notifyListeners();
      return;
    }
    await _syncPracticeTrackForCurrentScore();
    _audioPlaying = true;
    SoundService.instance.startLoop(
      'practice',
      volume: 0.35,
      speed: _playbackSpeed,
    );
    _startAudioTimer();
    notifyListeners();
  }

  void _seekPracticeAudio(double seconds) {
    final clamped = seconds.clamp(
      0.0,
      _score.audioDurationSec > 0 ? _score.audioDurationSec.toDouble() : 0.0,
    );
    _audioPositionSec = clamped;
    SoundService.instance.seekLoop(
      'practice',
      Duration(milliseconds: (clamped * 1000).round()),
    );
  }

  void _startAudioTimer() {
    _audioTimer?.cancel();
    _audioTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!_audioPlaying) return;
      _audioPositionSec += 0.25 * _playbackSpeed;
      if (_abLoopEnabled && _audioPositionSec >= _loopEndSec) {
        _audioPositionSec = _loopStartSec;
        SoundService.instance.seekLoop(
          'practice',
          Duration(milliseconds: (_loopStartSec * 1000).round()),
        );
      } else if (_audioPositionSec >= _score.audioDurationSec) {
        _seekPracticeAudio(_abLoopEnabled ? _loopStartSec : 0);
      }
      notifyListeners();
    });
  }

  void seekAudio(double seconds) {
    _seekPracticeAudio(seconds);
    notifyListeners();
  }

  void toggleAbLoop() {
    _abLoopEnabled = !_abLoopEnabled;
    if (_abLoopEnabled &&
        (_audioPositionSec < _loopStartSec || _audioPositionSec > _loopEndSec)) {
      _seekPracticeAudio(_loopStartSec);
    }
    notifyListeners();
  }

  void setPlaybackSpeed(double speed) {
    _playbackSpeed = speed;
    if (_audioPlaying) {
      SoundService.instance.setLoopSpeed('practice', _playbackSpeed);
    }
    notifyListeners();
  }

  void setLoopMarkerA() {
    _loopStartSec = _audioPositionSec.clamp(0, _loopEndSec - 4);
    notifyListeners();
  }

  void setLoopMarkerB() {
    _loopEndSec = _audioPositionSec.clamp(
      _loopStartSec + 4,
      _score.audioDurationSec.toDouble(),
    );
    notifyListeners();
  }

  void updateScoreMetadata(ScoreItem updated) {
    final scoreChanged = updated.id != _score.id;
    _score = updated;
    _library.updateScore(updated);
    notifyListeners();
    if (scoreChanged) {
      _stopPracticePlayback();
      unawaited(_syncPracticeTrackForCurrentScore());
    }
  }

  int _parseBeatsPerBar(String timeSig) {
    final parts = timeSig.split('/');
    final top = int.tryParse(parts.first) ?? 4;
    if (top == 6 || top == 12) return 6;
    if (top == 3) return 3;
    if (top == 2) return 2;
    return 4;
  }

  @override
  void dispose() {
    _metronome.stop();
    _audioTimer?.cancel();
    SoundService.instance.stopLoop('practice');
    SoundService.instance.keepDeviceOpen(false);
    SoundService.instance.ready.removeListener(_onSoundChanged);
    SoundService.instance.error.removeListener(_onSoundChanged);
    super.dispose();
  }
}