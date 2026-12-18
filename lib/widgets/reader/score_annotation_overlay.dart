
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../models/score_models.dart';
import '../../theme/theme.dart';

class ScoreAnnotationOverlay extends StatefulWidget {
  final int pageIndex;
  final List<ScoreAnnotation> annotations;
  final bool annotationMode;
  final AnnotationTool activeTool;
  final int activeColorIndex;
  final double strokeWidth;
  final double strokeOpacity;
  final String activeStamp;
  final ValueChanged<ScoreAnnotation> onAddAnnotation;

  const ScoreAnnotationOverlay({
    super.key,
    required this.pageIndex,
    required this.annotations,
    required this.annotationMode,
    required this.activeTool,
    required this.activeColorIndex,
    required this.strokeWidth,
    required this.strokeOpacity,
    required this.activeStamp,
    required this.onAddAnnotation,
  });

  @override
  State<ScoreAnnotationOverlay> createState() => _ScoreAnnotationOverlayState();
}

class _ScoreAnnotationOverlayState extends State<ScoreAnnotationOverlay> {
  List<ScorePoint> _draftPoints = [];

  Color _resolveColor(AppColorsExtension appColors, int idx) {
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
          pageIndex: widget.pageIndex,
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
            pageIndex: widget.pageIndex,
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
      pageIndex: widget.pageIndex,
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

  @override
  Widget build(BuildContext context) {
    final appColors = Theme.of(context).extension<AppColorsExtension>()!;
    final pageAnnotations = widget.annotations
        .where((a) => a.pageIndex == widget.pageIndex)
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return IgnorePointer(
          ignoring: !widget.annotationMode,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown: widget.annotationMode ? (d) => _handleTapDown(d, size) : null,
            onPanStart: widget.annotationMode ? (d) => _onPanStart(d, size) : null,
            onPanUpdate: widget.annotationMode ? (d) => _onPanUpdate(d, size) : null,
            onPanEnd: widget.annotationMode ? _onPanEnd : null,
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _ChordProAnnotationPainter(
                  annotations: pageAnnotations,
                  draftPoints: _draftPoints,
                  draftTool: widget.activeTool,
                  draftColor: _resolveColor(appColors, widget.activeColorIndex),
                  draftWidth: widget.strokeWidth,
                  draftOpacity: widget.activeTool == AnnotationTool.highlighter
                      ? AppTheme.opacityHighlighter
                      : widget.strokeOpacity,
                  colorResolver: (idx) => _resolveColor(appColors, idx),
                  paperBg: appColors.sheetPaper,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ChordProAnnotationPainter extends CustomPainter {
  final List<ScoreAnnotation> annotations;
  final List<ScorePoint> draftPoints;
  final AnnotationTool draftTool;
  final Color draftColor;
  final double draftWidth;
  final double draftOpacity;
  final Color Function(int) colorResolver;
  final Color paperBg;

  const _ChordProAnnotationPainter({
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
  bool shouldRepaint(covariant _ChordProAnnotationPainter oldDelegate) => true;
}