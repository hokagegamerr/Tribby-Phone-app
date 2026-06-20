import 'package:flutter/material.dart';
import '../data/data_manager.dart';

class CashFlowBarChart extends StatelessWidget {
  final List<MonthlyTotal> data;
  final Color incomeColor;
  final Color expenseColor;
  final Color labelColor;

  const CashFlowBarChart({
    super.key,
    required this.data,
    required this.incomeColor,
    required this.expenseColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    double maxVal = data.expand((m) => [m.income, m.expense]).reduce((a, b) => a > b ? a : b);
    if (maxVal == 0) maxVal = 1;

    return Container(
      height: 180,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((m) => _BarGroup(
          total: m,
          maxVal: maxVal,
          incomeColor: incomeColor,
          expenseColor: expenseColor,
          labelColor: labelColor,
        )).toList(),
      ),
    );
  }
}

class _BarGroup extends StatelessWidget {
  final MonthlyTotal total;
  final double maxVal;
  final Color incomeColor, expenseColor, labelColor;

  const _BarGroup({required this.total, required this.maxVal, required this.incomeColor, required this.expenseColor, required this.labelColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _Bar(value: total.income, max: maxVal, color: incomeColor),
            const SizedBox(width: 4),
            _Bar(value: total.expense, max: maxVal, color: expenseColor),
          ],
        ),
        const SizedBox(height: 8),
        Text(total.label, style: TextStyle(fontSize: 10, color: labelColor, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  final double value, max;
  final Color color;

  const _Bar({required this.value, required this.max, required this.color});

  @override
  Widget build(BuildContext context) {
    final double height = (value / max * 130).clamp(4.0, 130.0);
    return Container(
      width: 12,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 4)],
      ),
    );
  }
}