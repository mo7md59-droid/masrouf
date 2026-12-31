import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/weekly_report.dart';

class CategoryDonutChart extends StatelessWidget {
  final List<CategorySummary> categories;
  final double totalExpense;
  final double size;

  const CategoryDonutChart({
    super.key,
    required this.categories,
    required this.totalExpense,
    this.size = 180,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutPainter(
              categories: categories,
              totalExpense: totalExpense,
              emptyColor: colorScheme.outlineVariant,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'الإجمالي',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${totalExpense.toStringAsFixed(0)} ر.س',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<CategorySummary> categories;
  final double totalExpense;
  final Color emptyColor;

  _DonutPainter({
    required this.categories,
    required this.totalExpense,
    required this.emptyColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 24.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final bgPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = emptyColor.withValues(alpha: 0.35);
    canvas.drawCircle(center, radius, bgPaint);

    if (totalExpense <= 0) return;

    var startAngle = -math.pi / 2;
    for (final item in categories) {
      if (item.amount <= 0) continue;
      final sweep = (item.amount / totalExpense) * 2 * math.pi;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = item.category.color;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.totalExpense != totalExpense ||
        oldDelegate.categories != categories;
  }
}
