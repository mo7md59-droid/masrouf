import 'package:material_ui/material_ui.dart';

import '../../models/expense_category.dart';
import '../../models/transaction_record.dart';
import '../../models/weekly_report.dart';
import '../../services/saturday_report_service.dart';
import '../../services/storage_service.dart';

class HomeScreen extends StatelessWidget {
  final WeeklyReport currentWeekReport;
  final List<TransactionRecord> recentTransactions;
  final AppSettings settings;
  final VoidCallback onOpenReport;
  final VoidCallback onOpenTransactions;
  final VoidCallback onOpenAddSms;

  const HomeScreen({
    super.key,
    required this.currentWeekReport,
    required this.recentTransactions,
    required this.settings,
    required this.onOpenReport,
    required this.onOpenTransactions,
    required this.onOpenAddSms,
  });

  @override
  Widget build(BuildContext context) {
    final reportService = const SaturdayReportService();
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final daysUntilSat = (DateTime.saturday - now.weekday + 7) % 7;
    final satLabel =
        daysUntilSat == 0 ? 'اليوم السبت' : 'بعد $daysUntilSat ${daysUntilSat == 1 ? 'يوم' : 'أيام'}';
    final topCat = currentWeekReport.topCategory;
    final change = currentWeekReport.changePercent;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Weekly Summary Card
        Card(
          color: colorScheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'مصروفات هذا الأسبوع',
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Chip(
                      avatar: const Icon(Icons.calendar_today_rounded, size: 14),
                      label: Text(
                        'التقرير: $satLabel',
                        style: const TextStyle(fontSize: 12),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  reportService.formatMoney(currentWeekReport.totalExpense),
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 16,
                  runSpacing: 6,
                  children: [
                    Text(
                      'الدخل: ${reportService.formatMoney(currentWeekReport.totalIncome)}',
                      style: TextStyle(color: colorScheme.onPrimaryContainer),
                    ),
                    if (change != null)
                      Text(
                        '${change > 0 ? '↑' : '↓'} ${change.abs().toStringAsFixed(1)}% عن السابق',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    if (topCat != null)
                      Text(
                        'الأعلى: ${topCat.category.emoji} ${topCat.category.nameAr}',
                        style: TextStyle(color: colorScheme.onPrimaryContainer),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    FilledButton.icon(
                      onPressed: onOpenReport,
                      icon: const Icon(Icons.pie_chart_rounded, size: 18),
                      label: const Text('تقرير السبت'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: onOpenAddSms,
                      icon: const Icon(Icons.add_comment_rounded, size: 18),
                      label: const Text('لصق رسالة'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Categories Grid
        Row(
          children: [
            const Text(
              'التصنيفات هذا الأسبوع',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Text(
              'إشعار السبت ${settings.formattedTime}',
              style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: currentWeekReport.categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemBuilder: (context, index) {
            final item = currentWeekReport.categories[index];
            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(item.category.icon, color: item.category.color, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          item.category.nameAr,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Text(
                          '${item.percentage.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      reportService.formatMoney(item.amount),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: (item.percentage / 100.0).clamp(0.0, 1.0),
                        minHeight: 5,
                        color: item.category.color,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),

        // Recent Transactions
        Row(
          children: [
            const Text(
              'آخر الحركات',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            TextButton(
              onPressed: onOpenTransactions,
              child: const Text('عرض الكل'),
            ),
          ],
        ),
        if (recentTransactions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('لا توجد حركات بعد. أضف رسالة بنك أو فعّل المزامنة.'),
            ),
          )
        else
          ...recentTransactions.take(5).map((tx) {
            final cat = ExpenseCategory.byId(tx.category);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: tx.isIncome
                    ? Colors.green.withValues(alpha: 0.15)
                    : cat.color.withValues(alpha: 0.15),
                child: Icon(
                  tx.isIncome ? Icons.south_west_rounded : cat.icon,
                  color: tx.isIncome ? Colors.green : cat.color,
                ),
              ),
              title: Text(
                tx.merchant,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${tx.bank} • ${tx.isIncome ? 'إيداع' : cat.nameAr} • ${reportService.formatShortDate(tx.date)}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Text(
                '${tx.isIncome ? '+' : '-'}${tx.amount.toStringAsFixed(2)} ر.س',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: tx.isIncome ? Colors.green : null,
                ),
              ),
            );
          }),
      ],
    );
  }
}
