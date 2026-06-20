import 'package:flutter/material.dart';

/// A single line series to draw.
class LineSeries {
  final List<double> values;
  final Color color;
  final bool fill;

  LineSeries({required this.values, required this.color, this.fill = true});
}

/// Lightweight multi-series line chart drawn with CustomPainter.
/// No external chart library — minimal CPU/memory overhead.
class MiniLineChart extends StatelessWidget {
  final List<LineSeries> series;
  final List<String>? xLabels;
  final double height;
  final Color gridColor;
  final Color labelColor;
  final bool zeroLine;

  const MiniLineChart({
    super.key,
    required this.series,
    this.xLabels,
    this.height = 180,
    required this.gridColor,
    required this.labelColor,
    this.zeroLine = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _LineChartPainter(
          series: series,
          xLabels: xLabels,
          gridColor: gridColor,
          labelColor: labelColor,
          zeroLine: zeroLine,
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<LineSeries> series;
  final List<String>? xLabels;
  final Color gridColor;
  final Color labelColor;
  final bool zeroLine;

  _LineChartPainter({
    required this.series,
    required this.xLabels,
    required this.gridColor,
    required this.labelColor,
    required this.zeroLine,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final allValues = series.expand((s) => s.values).toList();
    if (allValues.isEmpty) return;

    double minV = allValues.reduce((a, b) => a < b ? a : b);
    double maxV = allValues.reduce((a, b) => a > b ? a : b);
    if (zeroLine) minV = minV > 0 ? 0 : minV;
    if (minV == maxV) {
      maxV = minV + 1;
      minV = minV - 1;
    }
    final range = maxV - minV;

    const leftPad = 8.0;
    const rightPad = 8.0;
    const topPad = 8.0;
    final bottomPad = xLabels != null ? 22.0 : 8.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    // Horizontal grid lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = topPad + chartHeight * i / 3;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
    }

    // Zero line
    if (zeroLine && minV < 0 && maxV > 0) {
      final zeroY = topPad + chartHeight * (1 - (0 - minV) / range);
      final zeroPaint = Paint()
        ..color = labelColor.withOpacity(0.4)
        ..strokeWidth = 1;
      canvas.drawLine(Offset(leftPad, zeroY), Offset(size.width - rightPad, zeroY), zeroPaint);
    }

    // Draw each series
    for (final s in series) {
      if (s.values.isEmpty) continue;
      final points = <Offset>[];
      final n = s.values.length;
      for (int i = 0; i < n; i++) {
        final x = n == 1
            ? leftPad + chartWidth / 2
            : leftPad + chartWidth * i / (n - 1);
        final y = topPad + chartHeight * (1 - (s.values[i] - minV) / range);
        points.add(Offset(x, y));
      }

      // Fill area under line
      if (s.fill) {
        final fillPath = Path()..moveTo(points.first.dx, topPad + chartHeight);
        for (final p in points) {
          fillPath.lineTo(p.dx, p.dy);
        }
        fillPath.lineTo(points.last.dx, topPad + chartHeight);
        fillPath.close();
        canvas.drawPath(fillPath, Paint()..color = s.color.withOpacity(0.12));
      }

      // Line
      final linePaint = Paint()
        ..color = s.color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(linePath, linePaint);

      // Dots (only when few points)
      if (n <= 12) {
        final dotPaint = Paint()..color = s.color;
        for (final p in points) {
          canvas.drawCircle(p, 3, dotPaint);
        }
      }
    }

    // X-axis labels
    if (xLabels != null && xLabels!.isNotEmpty) {
      final n = xLabels!.length;
      for (int i = 0; i < n; i++) {
        final x = n == 1
            ? leftPad + chartWidth / 2
            : leftPad + chartWidth * i / (n - 1);
        final tp = TextPainter(
          text: TextSpan(
            text: xLabels![i],
            style: TextStyle(color: labelColor, fontSize: 10),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        double dx = x - tp.width / 2;
        dx = dx.clamp(0, size.width - tp.width);
        tp.paint(canvas, Offset(dx, size.height - bottomPad + 4));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) => true;
}
