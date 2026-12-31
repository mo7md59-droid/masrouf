import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/transaction_record.dart';
import '../../services/saturday_report_service.dart';
import '../widgets/category_donut_chart.dart';

class SaturdayReportScreen extends StatefulWidget {
  final List<TransactionRecord> transactions;

  const SaturdayReportScreen({super.key, required this.transactions});

  @override
  State<SaturdayReportScreen> createState() => _SaturdayReportScreenState();
}

class _SaturdayReportScreenState extends State<SaturdayReportScreen> {
  final SaturdayReportService _reportService = const SaturdayReportService();
  int _weekOffset = 0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final report = _reportService.buildReport(
      widget.transactions,
      reference: DateTime.now(),
      weekOffset: _weekOffset,
    );
    final shareText = _reportService.formatShareText(report);
    final change = report.changePercent;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Week switcher header
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'الأسبوع السابق',
                  onPressed: () => setState(() => _weekOffset--),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        _weekOffset == 0
                            ? 'تقرير السبت — هذا الأسبوع'
                            : _weekOffset == -1
                                ? 'تقرير السبت — الأسبوع الماضي'
                                : 'تقرير السبت (قبل ${_weekOffset.abs()} أسابيع)',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_reportService.formatShortDate(report.weekStart)} ← ${_reportService.formatShortDate(report.weekEnd)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'الأسبوع التالي',
                  onPressed: _weekOffset < 0
                      ? () => setState(() => _weekOffset++)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Key metrics row
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'المصروفات',
                value: _reportService.formatMoney(report.totalExpense),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'الدخل',
                value: _reportService.formatMoney(report.totalIncome),
                valueColor: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MetricTile(
                label: 'متوسط اليوم',
                value: _reportService.formatMoney(report.dailyAverage),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricTile(
                label: 'عن الأسبوع السابق',
                value: change == null
                    ? '—'
                    : '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}%',
                valueColor: change == null
                    ? null
                    : (change > 0 ? Colors.redAccent : Colors.green),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Donut chart + Breakdown
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'توزيع المصروفات حسب الفئة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                CategoryDonutChart(
                  categories: report.categories,
                  totalExpense: report.totalExpense,
                ),
                const SizedBox(height: 16),
                ...report.categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(cat.category.emoji),
                            const SizedBox(width: 6),
                            Text(
                              cat.category.nameAr,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '(${cat.count})',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${_reportService.formatMoney(cat.amount)} • ${cat.percentage.toStringAsFixed(0)}%',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (cat.percentage / 100.0).clamp(0.0, 1.0),
                            minHeight: 8,
                            color: cat.category.color,
                            backgroundColor: colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Shareable text card
        Card(
          elevation: 0,
          color: colorScheme.surfaceContainerHighest,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Text(
                      'ملخص قابل للمشاركة',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: shareText));
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم نسخ تقرير السبت — جاهز للصق في واتساب'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('نسخ التقرير'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(shareText, style: const TextStyle(fontSize: 13, height: 1.5)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetricTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
