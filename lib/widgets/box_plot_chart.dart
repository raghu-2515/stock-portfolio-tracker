import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class BoxPlotData {
  final String label;
  final double min;
  final double q1;
  final double median;
  final double q3;
  final double max;
  final bool isUp;

  BoxPlotData({
    required this.label,
    required this.min,
    required this.q1,
    required this.median,
    required this.q3,
    required this.max,
    required this.isUp,
  });
}

class BoxPlotPainter extends CustomPainter {
  final List<BoxPlotData> boxes;
  final double chartMinY;
  final double chartMaxY;
  final int labelInterval;
  final String Function(double)? formatYLabel;
  final bool showMedianLine;

  static const double leftMargin = 58.0;
  static const double rightMargin = 8.0;
  static const double topMargin = 8.0;
  static const double bottomMargin = 38.0;

  BoxPlotPainter({
    required this.boxes,
    required this.chartMinY,
    required this.chartMaxY,
    required this.labelInterval,
    this.formatYLabel,
    this.showMedianLine = false,
  });

  double _toCanvasY(double value, double totalHeight) {
    final chartHeight = totalHeight - topMargin - bottomMargin;
    final ratio = (value - chartMinY) / (chartMaxY - chartMinY);
    return topMargin + chartHeight * (1.0 - ratio);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - leftMargin - rightMargin;
    final chartHeight = size.height - topMargin - bottomMargin;

    canvas.save();

    // Border
    final borderPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(
      Rect.fromLTWH(leftMargin, topMargin, chartWidth, chartHeight),
      borderPaint,
    );

    // Horizontal grid lines + Y labels
    const gridCount = 5;
    final gridPaint = Paint()
      ..color = const Color(0xFFE5E7EB)
      ..strokeWidth = 1;

    for (int i = 0; i <= gridCount; i++) {
      final value = chartMinY + (chartMaxY - chartMinY) * i / gridCount;
      final y = _toCanvasY(value, size.height);
      canvas.drawLine(
          Offset(leftMargin, y), Offset(leftMargin + chartWidth, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: formatYLabel?.call(value) ?? '\$${value.toStringAsFixed(0)}',
          style: const TextStyle(fontSize: 10, color: Color(0xFF6B7280)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftMargin - tp.width - 4, y - tp.height / 2));
    }

    // Clip drawing of boxes to chart area
    canvas.clipRect(
        Rect.fromLTWH(leftMargin, topMargin, chartWidth, chartHeight));

    // Box plots
    final slotWidth = chartWidth / boxes.length;
    final rawBoxW = slotWidth * 0.55;
    final boxW = rawBoxW.clamp(4.0, 20.0);

    for (int i = 0; i < boxes.length; i++) {
      final box = boxes[i];
      final cx = leftMargin + slotWidth * i + slotWidth / 2;

      final color =
          box.isUp ? const Color(0xFF10B981) : const Color(0xFFEF4444);

      final yMin = _toCanvasY(box.min, size.height);
      final yQ1 = _toCanvasY(box.q1, size.height);
      final yMed = _toCanvasY(box.median, size.height);
      final yQ3 = _toCanvasY(box.q3, size.height);
      final yMax = _toCanvasY(box.max, size.height);

      final whiskerPaint = Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final boxFillPaint = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;
      final boxBorderPaint = Paint()
        ..color = color
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      final medianPaint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;

      // Lower whisker (Q1 → min)
      canvas.drawLine(Offset(cx, yQ1), Offset(cx, yMin), whiskerPaint);
      canvas.drawLine(Offset(cx - boxW / 4, yMin),
          Offset(cx + boxW / 4, yMin), whiskerPaint);

      // IQR box (Q3 top, Q1 bottom — canvas Y is inverted)
      final boxRect =
          Rect.fromLTRB(cx - boxW / 2, yQ3, cx + boxW / 2, yQ1);
      canvas.drawRect(boxRect, boxFillPaint);
      canvas.drawRect(boxRect, boxBorderPaint);

      // Median line
      canvas.drawLine(
          Offset(cx - boxW / 2, yMed), Offset(cx + boxW / 2, yMed), medianPaint);

      // Upper whisker (Q3 → max)
      canvas.drawLine(Offset(cx, yQ3), Offset(cx, yMax), whiskerPaint);
      canvas.drawLine(Offset(cx - boxW / 4, yMax),
          Offset(cx + boxW / 4, yMax), whiskerPaint);
    }

    if (showMedianLine && boxes.length > 1) {
      final medianPoints = List<Offset>.generate(boxes.length, (i) {
        final cx = leftMargin + slotWidth * i + slotWidth / 2;
        return Offset(cx, _toCanvasY(boxes[i].median, size.height));
      });

      final linePaint = Paint()
        ..color = const Color(0xFF667EEA)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final path = Path()..moveTo(medianPoints.first.dx, medianPoints.first.dy);
      for (final point in medianPoints.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, linePaint);

      final dotPaint = Paint()
        ..color = const Color(0xFF667EEA)
        ..style = PaintingStyle.fill;
      for (final point in medianPoints) {
        canvas.drawCircle(point, 2.5, dotPaint);
      }
    }

    canvas.restore();

    // X-axis labels (drawn after restore so they appear below clip area)
    for (int i = 0; i < boxes.length; i++) {
      if (i % labelInterval != 0) continue;
      final cx = leftMargin + slotWidth * i + slotWidth / 2;
      final tp = TextPainter(
        text: TextSpan(
          text: boxes[i].label,
          style: const TextStyle(fontSize: 9, color: Color(0xFF6B7280)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas,
          Offset(cx - tp.width / 2,
              topMargin + chartHeight + 6));
    }
  }

  @override
  bool shouldRepaint(covariant BoxPlotPainter oldDelegate) {
    return oldDelegate.boxes != boxes ||
        oldDelegate.chartMinY != chartMinY ||
        oldDelegate.chartMaxY != chartMaxY ||
        oldDelegate.labelInterval != labelInterval ||
        oldDelegate.showMedianLine != showMedianLine;
  }
}
