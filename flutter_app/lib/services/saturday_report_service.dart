import '../models/expense_category.dart';
import '../models/transaction_record.dart';
import '../models/weekly_report.dart';

/// Computes Sunday -> Saturday weekly reports and WhatsApp-ready summaries.
class SaturdayReportService {
  const SaturdayReportService();

  /// Returns (start: Sunday 00:00:00, end: Saturday 23:59:59.999) for [reference] shifted by [weekOffset].
  ({DateTime start, DateTime end}) weekBounds(DateTime reference, {int weekOffset = 0}) {
    // Dart weekday: Mon=1 .. Sat=6, Sun=7. Convert so Sun=0 .. Sat=6.
    final daysSinceSunday = reference.weekday % 7;
    final start = DateTime(
      reference.year,
      reference.month,
      reference.day - daysSinceSunday + (weekOffset * 7),
    );
    final end = DateTime(
      start.year,
      start.month,
      start.day + 6,
      23,
      59,
      59,
      999,
    );
    return (start: start, end: end);
  }

  /// Calculates the next Saturday occurrence at [hour]:[minute].
  DateTime nextSaturdayAt(DateTime now, {required int hour, required int minute}) {
    // Dart weekday: Saturday == 6.
    var daysUntil = (DateTime.saturday - now.weekday + 7) % 7;
    var candidate = DateTime(now.year, now.month, now.day + daysUntil, hour, minute);
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  WeeklyReport buildReport(
    List<TransactionRecord> allTransactions, {
    required DateTime reference,
    int weekOffset = 0,
  }) {
    final currentBounds = weekBounds(reference, weekOffset: weekOffset);
    final prevBounds = weekBounds(reference, weekOffset: weekOffset - 1);

    final currentTx = allTransactions
        .where((t) =>
            !t.date.isBefore(currentBounds.start) &&
            !t.date.isAfter(currentBounds.end))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final prevTx = allTransactions.where((t) =>
        !t.date.isBefore(prevBounds.start) && !t.date.isAfter(prevBounds.end));

    final expenses = currentTx.where((t) => t.isExpense).toList();
    final incomes = currentTx.where((t) => t.isIncome).toList();

    final totalExpense = expenses.fold<double>(0.0, (s, t) => s + t.amount);
    final totalIncome = incomes.fold<double>(0.0, (s, t) => s + t.amount);
    final prevExpense = prevTx
        .where((t) => t.isExpense)
        .fold<double>(0.0, (s, t) => s + t.amount);

    final totals = <ExpenseCategoryId, double>{
      for (final c in ExpenseCategory.all) c.id: 0.0,
    };
    final counts = <ExpenseCategoryId, int>{
      for (final c in ExpenseCategory.all) c.id: 0,
    };

    for (final tx in expenses) {
      totals[tx.category] = (totals[tx.category] ?? 0.0) + tx.amount;
      counts[tx.category] = (counts[tx.category] ?? 0) + 1;
    }

    final categories = ExpenseCategory.all.map((cat) {
      final amt = totals[cat.id] ?? 0.0;
      final pct = totalExpense > 0 ? (amt / totalExpense) * 100.0 : 0.0;
      return CategorySummary(
        category: cat,
        amount: amt,
        count: counts[cat.id] ?? 0,
        percentage: pct,
      );
    }).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    TransactionRecord? biggest;
    if (expenses.isNotEmpty) {
      biggest = expenses.reduce((a, b) => a.amount >= b.amount ? a : b);
    }

    return WeeklyReport(
      weekStart: currentBounds.start,
      weekEnd: currentBounds.end,
      totalExpense: totalExpense,
      totalIncome: totalIncome,
      previousWeekExpense: prevExpense,
      transactions: currentTx,
      categories: categories,
      biggestExpense: biggest,
    );
  }

  String formatMoney(double amount) {
    return '${amount.toStringAsFixed(2)} ر.س';
  }

  String formatShortDate(DateTime dt) {
    return '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}';
  }

  String formatShareText(WeeklyReport report) {
    final buffer = StringBuffer()
      ..writeln('📊 تقرير السبت الأسبوعي — تطبيق مصروفي')
      ..writeln('الفترة: ${formatShortDate(report.weekStart)} إلى ${formatShortDate(report.weekEnd)}')
      ..writeln('────────────────────')
      ..writeln('💸 إجمالي المصروفات: ${formatMoney(report.totalExpense)}')
      ..writeln('💰 إجمالي الدخل: ${formatMoney(report.totalIncome)}')
      ..writeln('🧾 عدد العمليات: ${report.transactions.length}');

    final change = report.changePercent;
    if (change != null) {
      final dir = change > 0 ? 'أعلى' : 'أقل';
      buffer.writeln('📈 مقارنة بالأسبوع السابق: $dir بنسبة ${change.abs().toStringAsFixed(1)}%');
    }

    buffer.writeln('\n📂 التوزيع حسب التصنيف:');
    for (final summary in report.categories) {
      if (summary.amount > 0) {
        buffer.writeln(
          '${summary.category.emoji} ${summary.category.nameAr}: ${formatMoney(summary.amount)} (${summary.percentage.toStringAsFixed(0)}%)',
        );
      }
    }

    if (report.biggestExpense != null) {
      buffer.writeln(
        '\n🔝 أعلى حركة: ${report.biggestExpense!.merchant} (${formatMoney(report.biggestExpense!.amount)})',
      );
    }

    return buffer.toString().trim();
  }
}
