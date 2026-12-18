// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gestion_partitions/widgets/reader/score_annotation_overlay.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/score_models.dart';
import '../providers/reader_provider.dart';
import '../theme/responsive_layout.dart';
import '../theme/theme.dart';
import '../widgets/library/metadata_editor_sheet.dart';
import '../widgets/reader/annotation_toolbar.dart';
import '../widgets/reader/audio_player_overlay.dart';
import '../widgets/reader/chord_pro_sheet_view.dart';
import '../widgets/reader/metronome_overlay.dart';
import '../widgets/reader/page_manager_sheet.dart';
import '../widgets/reader/score_sheet_canvas.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class ScoreReaderScreen extends StatefulWidget {
  const ScoreReaderScreen({super.key});

  @override
  State<ScoreReaderScreen> createState() => _ScoreReaderScreenState();
}

class _ScoreReaderScreenState extends State<ScoreReaderScreen> {
  final FocusNode _readerFocusNode = FocusNode(debugLabel: 'ScoreReaderFocus');
  DateTime? _lastTurnTime;

  @override
  void initState() {
    super.initState();
    _setWakeLock(true);
  }

  Future<void> _setWakeLock(bool enabled) async {
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Ignore si l'environnement ne supporte pas le verrou d'éveil
    }
  }

  @override
  void dispose() {
    _setWakeLock(false);
    _readerFocusNode.dispose();
    super.dispose();
  }

  bool _canTurnNow() {
    final now = DateTime.now();
    if (_lastTurnTime != null &&
        now.difference(_lastTurnTime!).inMilliseconds < 180) {
      return false;
    }
    _lastTurnTime = now;
    return true;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    // Ne pas capter les frappes si l'utilisateur tape dans un champ texte (ex. signet / métadonnées)
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null &&
        primaryFocus != node &&
        primaryFocus.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }

    final reader = context.read<ReaderProvider>();
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.keyN ||
        key == LogicalKeyboardKey.arrowDown) {
      if (_canTurnNow()) {
        reader.nextPage();
      }
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.backspace ||
        key == LogicalKeyboardKey.keyP ||
        key == LogicalKeyboardKey.arrowUp) {
      if (_canTurnNow()) {
        reader.previousPage();
      }
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  String _modeLabel(ReadingMode mode) {
    return switch (mode) {
      ReadingMode.singlePage => 'Mono page',
      ReadingMode.twoPageSideBySide => 'Double page',
      ReadingMode.halfPageTurn => 'Rotation par demi-page',
      ReadingMode.verticalScroll => 'Défilement vertical',
    };
  }

  void _openPageManager(BuildContext context, ReaderProvider reader) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PageManagerSheet(
        score: reader.score,
        currentPageIndex: reader.currentPageIndex,
        cropMargins: reader.score.cropMargins,
        onUpdatePageOrder: reader.updatePageOrder,
        onToggleCrop: reader.toggleMarginCrop,
        onJumpToPage: reader.jumpToPage,
        onAddBookmark: reader.addBookmark,
      ),
    );
  }

  void _openMetadata(BuildContext context, ReaderProvider reader) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MetadataEditorSheet(
        score: reader.score,
        onSave: reader.updateScoreMetadata,
      ),
    );
  }

  Widget _buildPageContent(ReaderProvider reader, int displayIndex) {
    final score = reader.score;
    final sourcePage = score.pageOrder[displayIndex];

    if (score.fileType == ScoreFileType.chordPro &&
        score.chordProContent != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ChordProSheetView(
            score: score,
            transposeSemitones: reader.transposeSemitones,
            fontScale: reader.chordFontScale,
            pageIndex: displayIndex,
            annotationMode: reader.annotationMode,
            onShiftTranspose: reader.shiftTranspose,
            onResetTranspose: reader.resetTranspose,
            onFontScaleChanged: reader.adjustChordFontScale,
            onPreviousPage: reader.previousPage,
            onNextPage: reader.nextPage,
            onPageCountChanged: (pageCount) {
              if (pageCount > 0 && score.pageOrder.length != pageCount) {
                reader.updateScoreMetadata(
                  score.copyWith(
                    pageOrder: List<int>.generate(pageCount, (i) => i),
                  ),
                );
              }
            },
          ),
          Positioned.fill(
            child: ScoreAnnotationOverlay(
              pageIndex: displayIndex,
              annotations: score.annotations,
              annotationMode: reader.annotationMode,
              activeTool: reader.activeTool,
              activeColorIndex: reader.activeColorIndex,
              strokeWidth: reader.strokeWidth,
              strokeOpacity: reader.strokeOpacity,
              activeStamp: reader.activeStamp,
              onAddAnnotation: reader.addAnnotation,
            ),
          ),
        ],
      );
    }

    return ScoreSheetCanvas(
      score: score,
      displayPageIndex: displayIndex,
      sourcePageNumber: sourcePage,
      cropMargins: score.cropMargins,
      halfPageMode: reader.readingMode == ReadingMode.halfPageTurn,
      isHalfPageLower: reader.isHalfPageLower,
      annotationMode: reader.annotationMode,
      activeTool: reader.activeTool,
      activeColorIndex: reader.activeColorIndex,
      strokeWidth: reader.strokeWidth,
      strokeOpacity: reader.strokeOpacity,
      activeStamp: reader.activeStamp,
      onAddAnnotation: reader.addAnnotation,
      onJumpToPage: reader.jumpToPage,
      onPreviousPage: reader.previousPage,
      onNextPage: reader.nextPage,
      onPdfPageCountDetected: (pageCount) {
        if (pageCount > 0 && score.pageOrder.length != pageCount) {
          reader.updateScoreMetadata(
            score.copyWith(
              pageOrder: List<int>.generate(pageCount, (i) => i),
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reader = context.watch<ReaderProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final score = reader.score;
    final isWide = !ResponsiveLayout.isMobileLayout(context);
    final showFlash = reader.metronomeRunning &&
        reader.metronomeMode == MetronomeDisplayMode.screenFlash &&
        reader.flashBeat;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.appBarTheme.systemOverlayStyle!,
      child: Focus(
        focusNode: _readerFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Scaffold(
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              border: showFlash
                  ? Border.all(
                color: reader.currentBeat == 0
                    ? colors.primary
                    : colors.secondary,
                width: AppTheme.borderThick * 2,
              )
                  : null,
            ),
            child: Stack(
              children: [
                // Dominant score stage
                Positioned.fill(
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.spacingSm,
                        AppTheme.readerBarHeight + AppTheme.spacingSm,
                        AppTheme.spacingSm,
                        AppTheme.readerBarHeight + AppTheme.spacingMd,
                      ),
                      child: switch (reader.readingMode) {
                        ReadingMode.verticalScroll => ListView.separated(
                          itemCount: reader.effectivePageCount,
                          separatorBuilder: (_, _) =>
                          const SizedBox(height: AppTheme.spacingMd),
                          itemBuilder: (context, idx) => SizedBox(
                            height: MediaQuery.sizeOf(context).height * 0.72,
                            child: _buildPageContent(reader, idx),
                          ),
                        ),
                        ReadingMode.twoPageSideBySide when isWide => Row(
                          children: [
                            Expanded(
                              child: _buildPageContent(
                                reader,
                                reader.currentPageIndex,
                              ),
                            ),
                            const SizedBox(width: AppTheme.spacingSm),
                            Expanded(
                              child: reader.currentPageIndex + 1 <
                                  reader.effectivePageCount
                                  ? _buildPageContent(
                                reader,
                                reader.currentPageIndex + 1,
                              )
                                  : Card(
                                child: Center(
                                  child: Text(
                                    'Fin de la partition',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        _ => _buildPageContent(reader, reader.currentPageIndex),
                      },
                    ),
                  ),
                ),

                // Floating Top Bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Container(
                      height: AppTheme.readerBarHeight,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSm,
                        vertical: AppTheme.spacingXs,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSm,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer.withValues(
                          alpha: AppTheme.opacityOverlay,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusMedium,
                        ),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            tooltip: 'Retour à la librairie',
                            onPressed: () => context.pop(),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  score.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  '${score.keySignature} · ${score.timeSignature} · ${_modeLabel(reader.readingMode)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spacingSm,
                              vertical: AppTheme.spacingXs,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusSmall,
                              ),
                            ),
                            child: Text(
                              '${reader.currentPageIndex + 1} / ${reader.effectivePageCount}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                          PopupMenuButton<ReadingMode>(
                            tooltip: 'Mode lecture',
                            initialValue: reader.readingMode,
                            icon: const Icon(Icons.chrome_reader_mode_rounded),
                            onSelected: reader.setReadingMode,
                            itemBuilder: (_) => ReadingMode.values
                                .map(
                                  (m) => PopupMenuItem(
                                value: m,
                                child: Text(_modeLabel(m)),
                              ),
                            )
                                .toList(),
                          ),
                          IconButton(
                            icon: const Icon(Icons.layers_rounded),
                            tooltip: 'Pages, recadrage et signets',
                            onPressed: () => _openPageManager(context, reader),
                          ),
                          IconButton(
                            icon: const Icon(Icons.tune_rounded),
                            tooltip: 'Métadonnées de la partition',
                            onPressed: () => _openMetadata(context, reader),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Floating Annotation Toolbar
                if (reader.annotationMode)
                  Positioned(
                    top: AppTheme.readerBarHeight + AppTheme.spacingMd,
                    left: AppTheme.spacingMd,
                    right: AppTheme.spacingMd,
                    child: SafeArea(
                      bottom: false,
                      child: ResponsiveLayout.constrain(
                        AnnotationToolbar(
                          activeTool: reader.activeTool,
                          activeColorIndex: reader.activeColorIndex,
                          strokeWidth: reader.strokeWidth,
                          strokeOpacity: reader.strokeOpacity,
                          activeStamp: reader.activeStamp,
                          canUndo: reader.canUndo,
                          canRedo: reader.canRedo,
                          onSelectTool: reader.setActiveTool,
                          onSelectColor: reader.setActiveColorIndex,
                          onStrokeWidthChanged: reader.setStrokeWidth,
                          onStrokeOpacityChanged: reader.setStrokeOpacity,
                          onSelectStamp: reader.setActiveStamp,
                          onUndo: reader.undoAnnotation,
                          onRedo: reader.redoAnnotation,
                          onClearPage: reader.clearPageAnnotations,
                        ),
                      ),
                    ),
                  ),

                // Floating Audio Practice Player
                if (reader.audioPanelOpen)
                  Positioned(
                    bottom: AppTheme.readerBarHeight + AppTheme.spacingMd,
                    left: AppTheme.spacingMd,
                    right: AppTheme.spacingMd,
                    child: SafeArea(
                      top: false,
                      child: ResponsiveLayout.constrain(
                        AudioPlayerOverlay(
                          trackTitle: score.audioTrackTitle,
                          artworkAsset: score.artworkAsset,
                          isCompact: reader.audioCompact,
                          isPlaying: reader.audioPlaying,
                          positionSec: reader.audioPositionSec,
                          totalDurationSec: score.audioDurationSec,
                          playbackSpeed: reader.playbackSpeed,
                          abLoopEnabled: reader.abLoopEnabled,
                          loopStartSec: reader.loopStartSec,
                          loopEndSec: reader.loopEndSec,
                          onTogglePlay: reader.toggleAudioPlay,
                          onSeek: reader.seekAudio,
                          onSpeedChanged: reader.setPlaybackSpeed,
                          onToggleAbLoop: reader.toggleAbLoop,
                          onSetLoopA: reader.setLoopMarkerA,
                          onSetLoopB: reader.setLoopMarkerB,
                          onToggleCompact: reader.toggleAudioSize,
                          onClose: reader.toggleAudioPanel,
                        ),
                      ),
                    ),
                  ),

                // Floating Metronome Panel
                if (reader.metronomePanelOpen)
                  Positioned(
                    bottom: AppTheme.readerBarHeight + AppTheme.spacingMd,
                    right: AppTheme.spacingMd,
                    left: AppTheme.spacingMd,
                    child: SafeArea(
                      top: false,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: MetronomeOverlay(
                          isRunning: reader.metronomeRunning,
                          bpm: reader.bpm,
                          beatsPerBar: reader.beatsPerBar,
                          currentBeat: reader.currentBeat,
                          mode: reader.metronomeMode,
                          isMuted: reader.isMuted,
                          soundError: reader.soundError,
                          onTogglePlay: reader.toggleMetronome,
                          onBpmChanged: reader.setBpm,
                          onBeatsPerBarChanged: reader.setBeatsPerBar,
                          onModeChanged: reader.setMetronomeMode,
                          onTapTempo: reader.tapTempo,
                          onToggleMute: reader.toggleMute,
                          onClose: reader.toggleMetronomePanel,
                          onRetrySound: reader.ensureSoundReady,
                        ),
                      ),
                    ),
                  ),

                // Bottom Studio Action Dock
                Positioned(
                  bottom: AppTheme.spacingXs,
                  left: AppTheme.spacingSm,
                  right: AppTheme.spacingSm,
                  child: SafeArea(
                    top: false,
                    child: ResponsiveLayout.constrain(
                      Container(
                        height: AppTheme.readerBarHeight,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSm,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainer.withValues(
                            alpha: AppTheme.opacityOverlay,
                          ),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMedium,
                          ),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded),
                              tooltip: 'Page précédente',
                              onPressed: reader.previousPage,
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.draw_rounded,
                                color: reader.annotationMode
                                    ? colors.primary
                                    : colors.onSurface,
                              ),
                              tooltip: 'Activer/désactiver les annotations',
                              onPressed: reader.toggleAnnotationMode,
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.av_timer_rounded,
                                color: reader.metronomeRunning ||
                                    reader.metronomePanelOpen
                                    ? colors.primary
                                    : colors.onSurface,
                              ),
                              tooltip: 'Métronome',
                              onPressed: reader.toggleMetronomePanel,
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.graphic_eq_rounded,
                                color: reader.audioPlaying ||
                                    reader.audioPanelOpen
                                    ? colors.primary
                                    : colors.onSurface,
                              ),
                              tooltip: 'Lecteur audio',
                              onPressed: reader.toggleAudioPanel,
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.crop_rounded,
                                color: score.cropMargins
                                    ? colors.primary
                                    : colors.onSurface,
                              ),
                              tooltip: 'Basculer le recadrage de la marge',
                              onPressed: reader.toggleMarginCrop,
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded),
                              tooltip: 'Page suivante',
                              onPressed: reader.nextPage,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}