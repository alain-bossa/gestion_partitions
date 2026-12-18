// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../services/chord_transposer.dart';
import '../../theme/theme.dart';

class ChordProSheetView extends StatefulWidget {
  final ScoreItem score;
  final int transposeSemitones;
  final double fontScale;
  final int pageIndex;
  final bool annotationMode;
  final ValueChanged<int> onShiftTranspose;
  final VoidCallback onResetTranspose;
  final ValueChanged<double> onFontScaleChanged;
  final ValueChanged<int>? onPageCountChanged;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;

  const ChordProSheetView({
    super.key,
    required this.score,
    required this.transposeSemitones,
    required this.fontScale,
    this.pageIndex = 0,
    this.annotationMode = false,
    required this.onShiftTranspose,
    required this.onResetTranspose,
    required this.onFontScaleChanged,
    this.onPageCountChanged,
    this.onPreviousPage,
    this.onNextPage,
  });

  @override
  State<ChordProSheetView> createState() => _ChordProSheetViewState();
}

class _ChordProSheetViewState extends State<ChordProSheetView> {
  int? _lastReportedPageCount;

  /// Estime le nombre maximal de lignes selon la hauteur disponible et le zoom.
  /// Augmentez la constante 38.0 (ex. 42.0) si la dernière ligne est coupée en bas.
  int _estimateMaxLines(double availableHeight, double fontScale) {
    final headerAllowance = availableHeight * 0.18;
    final usableHeight = (availableHeight - headerAllowance).clamp(160.0, 2000.0);
    final approxRowHeight =
    (38.0 * fontScale.clamp(0.7, 1.6)).clamp(26.0, 68.0);
    return (usableHeight / approxRowHeight).floor().clamp(8, 34);
  }

  /// Découpe les lignes en pages selon la hauteur disponible sans déborder en bas.
  List<List<dynamic>> _splitIntoPages(
      List<dynamic> lines, {
        required int maxLinesPerPage,
      }) {
    if (lines.isEmpty) return [<dynamic>[]];

    final minLinesBeforeSectionBreak =
    (maxLinesPerPage * 0.45).round().clamp(6, 16);
    final pages = <List<dynamic>>[];
    var current = <dynamic>[];

    for (final line in lines) {
      final isNewSection =
          line.sectionLabel != null && current.length >= minLinesBeforeSectionBreak;
      final isFull = current.length >= maxLinesPerPage;

      if (isNewSection || isFull) {
        pages.add(current);
        current = <dynamic>[line];
      } else {
        current.add(line);
      }
    }

    if (current.isNotEmpty) {
      pages.add(current);
    }

    return pages.isEmpty ? [<dynamic>[]] : pages;
  }

  void _notifyPageCountIfNeeded(int count) {
    if (_lastReportedPageCount == count) return;
    _lastReportedPageCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onPageCountChanged?.call(count);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final lines = ChordTransposer.parse(
      widget.score.chordProContent ?? '',
      semitones: widget.transposeSemitones,
    );
    final activeKey = ChordTransposer.transposeKey(
      widget.score.keySignature,
      widget.transposeSemitones,
    );

    return Container(
      decoration: BoxDecoration(
        color: appColors.sheetPaper,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxLinesForHeight = _estimateMaxLines(
            constraints.maxHeight,
            widget.fontScale,
          );
          final pages = _splitIntoPages(
            lines,
            maxLinesPerPage: maxLinesForHeight,
          );
          _notifyPageCountIfNeeded(pages.length);

          final safePageIndex = widget.pageIndex.clamp(0, pages.length - 1);
          final visibleLines = pages[safePageIndex];
          final edgeWidth = constraints.maxWidth * 0.16;

          return Stack(
            fit: StackFit.expand,
            children: [
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingSm,
                    ),
                    color: colors.surfaceContainerLow,
                    child: Wrap(
                      spacing: AppTheme.spacingSm,
                      runSpacing: AppTheme.spacingXs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Key:', style: theme.textTheme.labelMedium),
                            const SizedBox(width: AppTheme.spacingXs),
                            Chip(
                              label: Text(
                                widget.transposeSemitones == 0
                                    ? activeKey
                                    : '$activeKey (${widget.transposeSemitones > 0 ? '+' : ''}${widget.transposeSemitones})',
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline_rounded),
                              tooltip: 'Transpose down 1 semitone',
                              onPressed: () => widget.onShiftTranspose(-1),
                            ),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline_rounded),
                              tooltip: 'Transpose up 1 semitone',
                              onPressed: () => widget.onShiftTranspose(1),
                            ),
                            if (widget.transposeSemitones != 0)
                              TextButton(
                                onPressed: widget.onResetTranspose,
                                child: const Text('Orig'),
                              ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.text_decrease_rounded),
                              tooltip: 'Smaller lyrics',
                              onPressed: () => widget.onFontScaleChanged(
                                widget.fontScale - 0.1,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.text_increase_rounded),
                              tooltip: 'Larger lyrics',
                              onPressed: () => widget.onFontScaleChanged(
                                widget.fontScale + 0.1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(
                        widget.score.cropMargins
                            ? AppTheme.spacingMd
                            : AppTheme.spacingLg,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (safePageIndex == 0) ...[
                            Text(
                              widget.score.title,
                              style: AppTheme.scorePaperTitle(context),
                            ),
                            const SizedBox(height: AppTheme.spacingXs),
                            Text(
                              '${widget.score.composer} · ${widget.score.timeSignature} · ${widget.score.bpm} BPM',
                              style: AppTheme.scorePaperMeta(context),
                            ),
                            const SizedBox(height: AppTheme.spacingLg),
                          ] else ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  widget.score.title,
                                  style: AppTheme.scorePaperMeta(context),
                                ),
                                Text(
                                  'Page ${safePageIndex + 1} / ${pages.length}',
                                  style: AppTheme.scorePaperMeta(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTheme.spacingMd),
                          ],
                          ...visibleLines.map((line) {
                            if (line.sectionLabel != null) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                  top: AppTheme.spacingMd,
                                  bottom: AppTheme.spacingSm,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppTheme.spacingSm,
                                    vertical: AppTheme.spacingXs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.primaryContainer,
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusSmall,
                                    ),
                                  ),
                                  child: Text(
                                    line.sectionLabel!,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: colors.onPrimaryContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              );
                            }
                            if (line.segments.isEmpty) {
                              return const SizedBox(height: AppTheme.spacingMd);
                            }
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppTheme.spacingSm,
                              ),
                              child: Wrap(
                                runSpacing: 2,
                                children: line.segments.map<Widget>((seg) {
                                  return Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        seg.chord.isEmpty ? ' ' : '${seg.chord} ',
                                        style: AppTheme.chordLineStyle(
                                          context,
                                          widget.fontScale,
                                        ),
                                      ),
                                      Text(
                                        seg.lyric.isEmpty ? ' ' : seg.lyric,
                                        style: AppTheme.lyricLineStyle(
                                          context,
                                          widget.fontScale,
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Zones tactiles gauche / droite sous la barre de transposition
              if (!widget.annotationMode) ...[
                Positioned(
                  top: 56,
                  bottom: 0,
                  left: 0,
                  width: edgeWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onPreviousPage,
                  ),
                ),
                Positioned(
                  top: 56,
                  bottom: 0,
                  right: 0,
                  width: edgeWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onNextPage,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}