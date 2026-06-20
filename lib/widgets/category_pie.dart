import 'package:flutter/material.dart';
import 'dart:math' as math;

class PieSlice {
  final String label;
  final double value;
  final Color color;
  PieSlice({required this.label, required this.value, required this.color});
}

/// Lightweight donut chart drawn with CustomPainter, plus a legend.
class CategoryDonut extends StatelessWidget {
  final List<PieSlice> slices;
  final String centerText;
  final Color textColor;
  final Color centerColor;

  const CategoryDonut({
    super.key,
    required this.slices,
    required this.centerText,
    required this.textColor,
    required this.centerColor,
  });

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<double>(0, (s, p) => s + p.value);
    return Row(
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: CustomPaint(
            painter: _DonutPainter(slices: slices),
            child: Center(
              child: Text(
                centerText,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: centerColor),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: slices.map((s) {
              final pct = total > 0 ? (s.value / total * 100) : 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${s.label} (${pct.toStringAsFixed(0)}%)',
                        style: TextStyle(fontSize: 11, color: textColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<PieSlice> slices;
  _DonutPainter({required this.slices});

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, p) => s + p.value);
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 22.0;

    double startAngle = -math.pi / 2;
    for (final slice in slices) {
      final sweep = (slice.value / total) * 2 * math.pi;
      final paint = Paint()
        ..color = slice.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}