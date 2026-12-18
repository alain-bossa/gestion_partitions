import 'dart:math';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class ScoreSheetCanvas extends StatefulWidget {
  final ScoreItem score;
  final int displayPageIndex;
  final int sourcePageNumber;
  final bool cropMargins;
  final bool halfPageMode;
  final bool isHalfPageLower;
  final bool annotationMode;
  final AnnotationTool activeTool;
  final int activeColorIndex;
  final double strokeWidth;
  final double strokeOpacity;
  final String activeStamp;
  final ValueChanged<ScoreAnnotation> onAddAnnotation;
  final ValueChanged<int> onJumpToPage;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;
  final ValueChanged<int>? onPdfPageCountDetected;

  const ScoreSheetCanvas({
    super.key,
    required this.score,
    required this.displayPageIndex,
    required this.sourcePageNumber,
    required this.cropMargins,
    required this.halfPageMode,
    required this.isHalfPageLower,
    required this.annotationMode,
    required this.activeTool,
    required this.activeColorIndex,
    required this.strokeWidth,
    required this.strokeOpacity,
    required this.activeStamp,
    required this.onAddAnnotation,
    required this.onJumpToPage,
    this.onPreviousPage,
    this.onNextPage,
    this.onPdfPageCountDetected,
  });

  @override
  State<ScoreSheetCanvas> createState() => _ScoreSheetCanvasState();
}

class _ScoreSheetCanvasState extends State<ScoreSheetCanvas> {
  List<ScorePoint> _draftPoints = [];
  PdfViewerController? _pdfController;
  int? _lastReportedPageCount;

  void _syncPdfPage(PdfDocument document, PdfViewerController controller) {
    if (!controller.isReady || document.pages.isEmpty) return;
    if (_lastReportedPageCount != document.pages.length) {
      _lastReportedPageCount = document.pages.length;
      widget.onPdfPageCountDetected?.call(document.pages.length);
    }
    final targetPage = (widget.sourcePageNumber + 1).clamp(
      1,
      document.pages.length,
    );
    controller.goToPage(pageNumber: targetPage);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && controller.isReady) {
        _fitCurrentPage(controller, targetPage);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ScoreSheetCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controller = _pdfController;
    if (oldWidget.sourcePageNumber != widget.sourcePageNumber &&
        controller != null &&
        controller.isReady &&
        controller.pages.isNotEmpty) {
      final targetPage = (widget.sourcePageNumber + 1).clamp(
        1,
        controller.pages.length,
      );
      controller.goToPage(pageNumber: targetPage);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && controller.isReady) {
          _fitCurrentPage(controller, targetPage);
        }
      });
    }
  }

  Color _resolveAnnotationColor(AppColorsExtension appColors, int idx) {
    return switch (idx % 4) {
      0 => appColors.annotationRed,
      1 => appColors.annotationBlue,
      2 => appColors.annotationGreen,
      _ => appColors.annotationAmber,
    };
  }

  ScorePoint _normalize(Offset local, Size size) {
    return ScorePoint(
      (local.dx / size.width).clamp(0.02, 0.98),
      (local.dy / size.height).clamp(0.02, 0.98),
    );
  }

  Future<void> _handleTapDown(TapDownDetails details, Size size) async {
    if (!widget.annotationMode) return;
    final pt = _normalize(details.localPosition, size);

    if (widget.activeTool == AnnotationTool.stamp) {
      widget.onAddAnnotation(
        ScoreAnnotation(
          id: 'ann-${DateTime.now().microsecondsSinceEpoch}',
          pageIndex: widget.displayPageIndex,
          tool: AnnotationTool.stamp,
          points: [pt],
          colorIndex: widget.activeColorIndex,
          strokeWidth: widget.strokeWidth,
          opacity: widget.strokeOpacity,
          label: widget.activeStamp,
        ),
      );
      return;
    }

    if (widget.activeTool == AnnotationTool.textNote) {
      final controller = TextEditingController();
      final text = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Add Score Note'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. Ritardando into coda',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Place Note'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (text != null && text.isNotEmpty) {
        widget.onAddAnnotation(
          ScoreAnnotation(
            id: 'ann-${DateTime.now().microsecondsSinceEpoch}',
            pageIndex: widget.displayPageIndex,
            tool: AnnotationTool.textNote,
            points: [pt],
            colorIndex: widget.activeColorIndex,
            strokeWidth: widget.strokeWidth,
            opacity: widget.strokeOpacity,
            label: text,
          ),
        );
      }
    }
  }

  void _onPanStart(DragStartDetails details, Size size) {
    if (!widget.annotationMode || widget.activeTool == AnnotationTool.pan) {
      return;
    }
    if (widget.activeTool == AnnotationTool.stamp ||
        widget.activeTool == AnnotationTool.textNote) {
      return;
    }
    setState(() {
      _draftPoints = [_normalize(details.localPosition, size)];
    });
  }

  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (_draftPoints.isEmpty) return;
    final next = _normalize(details.localPosition, size);
    setState(() {
      if (widget.activeTool == AnnotationTool.circle ||
          widget.activeTool == AnnotationTool.rectangle) {
        _draftPoints = [_draftPoints.first, next];
      } else {
        _draftPoints = [..._draftPoints, next];
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_draftPoints.length < 2) {
      setState(() => _draftPoints = []);
      return;
    }
    final completed = ScoreAnnotation(
      id: 'ann-${DateTime.now().microsecondsSinceEpoch}',
      pageIndex: widget.displayPageIndex,
      tool: widget.activeTool,
      points: _draftPoints,
      colorIndex: widget.activeColorIndex,
      strokeWidth: widget.strokeWidth,
      opacity: widget.activeTool == AnnotationTool.highlighter
          ? AppTheme.opacityHighlighter
          : widget.strokeOpacity,
    );
    setState(() => _draftPoints = []);
    widget.onAddAnnotation(completed);
  }

  void _fitCurrentPage(PdfViewerController controller, int pageNumber) {
    if (!controller.isReady || controller.pages.isEmpty) return;
    final index = (pageNumber - 1).clamp(0, controller.pages.length - 1);
    final pageLayouts = controller.layout.pageLayouts;
    if (index >= pageLayouts.length) return;

    final pageRect = pageLayouts[index];
    if (pageRect.isEmpty) return;

    final matrix = controller.calcMatrixForRect(pageRect);
    controller.goTo(matrix);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColorsExtension>()!;
    final pageAnnotations = widget.score.annotations
        .where((a) => a.pageIndex == widget.displayPageIndex)
        .toList();
    final pageLinks = widget.score.linkPoints
        .where((lp) => lp.fromPage == widget.displayPageIndex)
        .toList();

    final marginPad = widget.cropMargins
        ? AppTheme.spacingSm
        : AppTheme.spacingMd;

    final hasBytes = widget.score.imageBytes != null &&
        widget.score.imageBytes!.isNotEmpty;
    final isPdf = widget.score.fileType == ScoreFileType.pdf && hasBytes;
    final isImage = widget.score.fileType == ScoreFileType.image && hasBytes;

    return Container(
      decoration: BoxDecoration(
        color: appColors.sheetPaper,
        borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: AppTheme.opacityHalfTurn),
            blurRadius: AppTheme.spacingLg,
            offset: const Offset(0, AppTheme.spacingXs),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return Stack(
            fit: StackFit.expand,
            children: [
              Padding(
                padding: EdgeInsets.all(isPdf ? AppTheme.spacingXs : marginPad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isPdf) ...[
                      if (widget.sourcePageNumber == 0) ...[
                        Text(
                          widget.score.title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.scorePaperTitle(context),
                        ),
                        const SizedBox(height: AppTheme.spacingXs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.score.subtitle,
                              style: AppTheme.scorePaperMeta(context),
                            ),
                            Text(
                              widget.score.composer,
                              style: AppTheme.scorePaperMeta(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingSm),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.score.title,
                              style: AppTheme.scorePaperMeta(context),
                            ),
                            Text(
                              'Page ${widget.sourcePageNumber + 1}',
                              style: AppTheme.scorePaperMeta(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingSm),
                      ],
                    ],
                    Expanded(
                      child: isPdf
                          ? PdfViewer.data(
                        widget.score.imageBytes!,
                        sourceName: '${widget.score.id}.pdf',
                        params: PdfViewerParams(
                          onViewerReady: (document, controller) {
                            _pdfController = controller;
                            _syncPdfPage(document, controller);
                          },
                        ),
                      )
                          : isImage
                          ? InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: Center(
                          child: Image.memory(
                            widget.score.imageBytes!,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          ),
                        ),
                      )
                          : RepaintBoundary(
                        child: CustomPaint(
                          painter: _EngravedScorePainter(
                            inkColor: appColors.sheetInk,
                            staffColor: appColors.sheetStaff,
                            pageSeed: widget.sourcePageNumber +
                                widget.score.id.hashCode,
                            timeSignature: widget.score.timeSignature,
                            bpm: widget.score.bpm,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Half-page turn visual guide overlay
              if (widget.halfPageMode)
                IgnorePointer(
                  child: Align(
                    alignment: widget.isHalfPageLower
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: 0.48,
                      widthFactor: 1.0,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.surface.withValues(
                            alpha: AppTheme.opacityHalfTurn,
                          ),
                          border: Border(
                            top: widget.isHalfPageLower
                                ? BorderSide.none
                                : BorderSide(
                              color: colors.primary,
                              width: AppTheme.borderThick,
                            ),
                            bottom: widget.isHalfPageLower
                                ? BorderSide(
                              color: colors.primary,
                              width: AppTheme.borderThick,
                            )
                                : BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Saved & draft annotations
              IgnorePointer(
                ignoring: !widget.annotationMode,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapDown: widget.annotationMode
                      ? (d) => _handleTapDown(d, size)
                      : null,
                  onPanStart: widget.annotationMode
                      ? (d) => _onPanStart(d, size)
                      : null,
                  onPanUpdate: widget.annotationMode
                      ? (d) => _onPanUpdate(d, size)
                      : null,
                  onPanEnd: widget.annotationMode ? _onPanEnd : null,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _AnnotationPainter(
                        annotations: pageAnnotations,
                        draftPoints: _draftPoints,
                        draftTool: widget.activeTool,
                        draftColor: _resolveAnnotationColor(
                          appColors,
                          widget.activeColorIndex,
                        ),
                        draftWidth: widget.strokeWidth,
                        draftOpacity: widget.activeTool ==
                            AnnotationTool.highlighter
                            ? AppTheme.opacityHighlighter
                            : widget.strokeOpacity,
                        colorResolver: (idx) =>
                            _resolveAnnotationColor(appColors, idx),
                        paperBg: appColors.sheetPaper,
                      ),
                    ),
                  ),
                ),
              ),

              // Clickable Link Points
              ...pageLinks.map(
                    (lp) => Positioned(
                  left: lp.normalizedX * size.width - AppTheme.spacingLg * 3,
                  top: lp.normalizedY * size.height,
                  child: ActionChip(
                    avatar: Icon(
                      Icons.shortcut_rounded,
                      size: AppTheme.iconXs,
                      color: colors.onPrimaryContainer,
                    ),
                    label: Text(lp.label),
                    backgroundColor: colors.primaryContainer,
                    labelStyle: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                    onPressed: () => widget.onJumpToPage(lp.toPage),
                  ),
                ),
              ),

              // Zones tactiles gauche / droite pour tourner les pages (hors mode annotation)
              if (!widget.annotationMode) ...[
                Positioned(
                  top: 0,
                  bottom: 0,
                  left: 0,
                  width: size.width * 0.22,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (widget.onPreviousPage != null) {
                        widget.onPreviousPage!();
                      } else if (widget.displayPageIndex > 0) {
                        widget.onJumpToPage(widget.displayPageIndex - 1);
                      }
                    },
                  ),
                ),
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  width: size.width * 0.22,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (widget.onNextPage != null) {
                        widget.onNextPage!();
                      } else {
                        widget.onJumpToPage(widget.displayPageIndex + 1);
                      }
                    },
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

class _EngravedScorePainter extends CustomPainter {
  final Color inkColor;
  final Color staffColor;
  final int pageSeed;
  final String timeSignature;
  final int bpm;

  const _EngravedScorePainter({
    required this.inkColor,
    required this.staffColor,
    required this.pageSeed,
    required this.timeSignature,
    required this.bpm,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final staffPaint = Paint()
      ..color = staffColor.withValues(alpha: 0.72)
      ..strokeWidth = 1.0;

    final inkPaint = Paint()
      ..color = inkColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.fill;

    final stemPaint = Paint()
      ..color = inkColor
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rng = Random(pageSeed);
    final systemCount = size.height > 460 ? 5 : 4;
    final systemHeight = size.height / systemCount;

    for (var s = 0; s < systemCount; s++) {
      final topY = s * systemHeight + systemHeight * 0.14;
      final staffGap = min(6.5, systemHeight * 0.055);
      final grandOffset = staffGap * 7.2;

      for (final base in [topY, topY + grandOffset]) {
        for (var line = 0; line < 5; line++) {
          final y = base + line * staffGap;
          canvas.drawLine(Offset(14, y), Offset(size.width - 8, y), staffPaint);
        }
      }

      final bottomStaffEnd = topY + grandOffset + 4 * staffGap;
      canvas.drawLine(
        Offset(14, topY),
        Offset(14, bottomStaffEnd),
        stemPaint..strokeWidth = 2.0,
      );

      const bars = 4;
      final usableWidth = size.width - 24;
      final barWidth = usableWidth / bars;

      for (var b = 0; b <= bars; b++) {
        final bx = 14 + b * barWidth;
        canvas.drawLine(
          Offset(bx, topY),
          Offset(bx, bottomStaffEnd),
          stemPaint..strokeWidth = b == bars ? 2.0 : 1.1,
        );
      }

      final clefPainter = TextPainter(
        text: TextSpan(
          text: '𝄞',
          style: TextStyle(
            color: inkColor,
            fontSize: staffGap * 6.0,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      clefPainter.paint(canvas, Offset(18, topY - staffGap * 0.8));

      final bassClefPainter = TextPainter(
        text: TextSpan(
          text: '𝄢',
          style: TextStyle(
            color: inkColor,
            fontSize: staffGap * 4.4,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      bassClefPainter.paint(
        canvas,
        Offset(19, topY + grandOffset - staffGap * 0.2),
      );

      for (var b = 0; b < bars; b++) {
        final barStart = 14 + b * barWidth + (b == 0 ? 34 : 14);
        final barEnd = 14 + (b + 1) * barWidth - 10;
        if (barEnd <= barStart + 10) continue;

        final notesInBar = 4;
        final stepX = (barEnd - barStart) / notesInBar;
        final beamPoints = <Offset>[];

        for (var n = 0; n < notesInBar; n++) {
          final nx = barStart + n * stepX;
          final pitchStep = rng.nextInt(7);
          final ny = topY + pitchStep * (staffGap * 0.55);

          canvas.save();
          canvas.translate(nx, ny);
          canvas.rotate(-0.3);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: staffGap * 1.45,
              height: staffGap * 1.0,
            ),
            inkPaint,
          );
          canvas.restore();

          final stemTop = Offset(nx + staffGap * 0.65, ny - staffGap * 3.4);
          canvas.drawLine(
            Offset(nx + staffGap * 0.65, ny),
            stemTop,
            stemPaint..strokeWidth = 1.3,
          );
          beamPoints.add(stemTop);

          final bassStep = rng.nextInt(5);
          final bassY = topY + grandOffset + bassStep * (staffGap * 0.7);
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(nx, bassY),
              width: staffGap * 1.35,
              height: staffGap * 0.95,
            ),
            inkPaint,
          );
          canvas.drawLine(
            Offset(nx - staffGap * 0.6, bassY),
            Offset(nx - staffGap * 0.6, bassY + staffGap * 3.0),
            stemPaint..strokeWidth = 1.2,
          );
        }

        if (beamPoints.length >= 2) {
          canvas.drawLine(
            beamPoints.first,
            beamPoints.last,
            stemPaint..strokeWidth = 2.6,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EngravedScorePainter oldDelegate) =>
      oldDelegate.pageSeed != pageSeed ||
          oldDelegate.inkColor != inkColor ||
          oldDelegate.staffColor != staffColor;
}

class _AnnotationPainter extends CustomPainter {
  final List<ScoreAnnotation> annotations;
  final List<ScorePoint> draftPoints;
  final AnnotationTool draftTool;
  final Color draftColor;
  final double draftWidth;
  final double draftOpacity;
  final Color Function(int) colorResolver;
  final Color paperBg;

  const _AnnotationPainter({
    required this.annotations,
    required this.draftPoints,
    required this.draftTool,
    required this.draftColor,
    required this.draftWidth,
    required this.draftOpacity,
    required this.colorResolver,
    required this.paperBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final ann in annotations) {
      _drawAnnotation(
        canvas,
        size,
        ann.tool,
        ann.points,
        colorResolver(ann.colorIndex).withValues(alpha: ann.opacity),
        ann.strokeWidth,
        ann.label,
      );
    }
    if (draftPoints.isNotEmpty) {
      _drawAnnotation(
        canvas,
        size,
        draftTool,
        draftPoints,
        draftColor.withValues(alpha: draftOpacity),
        draftWidth,
        null,
      );
    }
  }

  void _drawAnnotation(
      Canvas canvas,
      Size size,
      AnnotationTool tool,
      List<ScorePoint> points,
      Color color,
      double width,
      String? label,
      ) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = tool == AnnotationTool.highlighter ? width * 4.2 : width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (tool == AnnotationTool.pen || tool == AnnotationTool.highlighter) {
      final path = Path()
        ..moveTo(points.first.x * size.width, points.first.y * size.height);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].x * size.width, points[i].y * size.height);
      }
      canvas.drawPath(path, paint);
      return;
    }

    if (tool == AnnotationTool.circle && points.length >= 2) {
      final rect = Rect.fromPoints(
        Offset(points.first.x * size.width, points.first.y * size.height),
        Offset(points.last.x * size.width, points.last.y * size.height),
      );
      canvas.drawOval(rect, paint);
      return;
    }

    if (tool == AnnotationTool.rectangle && points.length >= 2) {
      final rect = Rect.fromPoints(
        Offset(points.first.x * size.width, points.first.y * size.height),
        Offset(points.last.x * size.width, points.last.y * size.height),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        paint,
      );
      return;
    }

    if ((tool == AnnotationTool.stamp || tool == AnnotationTool.textNote) &&
        label != null) {
      final center = Offset(
        points.first.x * size.width,
        points.first.y * size.height,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: color.withValues(alpha: 1.0),
            fontSize: tool == AnnotationTool.stamp ? 18 : 13,
            fontWeight: FontWeight.w700,
            fontStyle: tool == AnnotationTool.stamp
                ? FontStyle.italic
                : FontStyle.normal,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.45);

      if (tool == AnnotationTool.textNote) {
        final box = Rect.fromLTWH(
          center.dx - 8,
          center.dy - 6,
          tp.width + 16,
          tp.height + 12,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()..color = paperBg.withValues(alpha: 0.94),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(8)),
          Paint()
            ..color = color.withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      tp.paint(canvas, center);
    }
  }

  @override
  bool shouldRepaint(covariant _AnnotationPainter oldDelegate) => true;
}