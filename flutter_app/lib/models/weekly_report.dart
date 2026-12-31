import 'expense_category.dart';
import 'transaction_record.dart';

class CategorySummary {
  final ExpenseCategory category;
  final double amount;
  final int count;
  final double percentage;

  const CategorySummary({
    required this.category,
    required this.amount,
    required this.count,
    required this.percentage,
  });
}

class WeeklyReport {
  final DateTime weekStart; // Sunday 00:00:00
  final DateTime weekEnd; // Saturday 23:59:59
  final double totalExpense;
  final double totalIncome;
  final double previousWeekExpense;
  final List<TransactionRecord> transactions;
  final List<CategorySummary> categories;
  final TransactionRecord? biggestExpense;

  const WeeklyReport({
    required this.weekStart,
    required this.weekEnd,
    required this.totalExpense,
    required this.totalIncome,
    required this.previousWeekExpense,
    required this.transactions,
    required this.categories,
    required this.biggestExpense,
  });

  double get net => totalIncome - totalExpense;
  double get dailyAverage => totalExpense / 7.0;

  /// Percentage change compared to previous week (null if no prior expense).
  double? get changePercent {
    if (previousWeekExpense <= 0) return null;
    return ((totalExpense - previousWeekExpense) / previousWeekExpense) * 100.0;
  }

  CategorySummary? get topCategory {
    if (categories.isEmpty || categories.first.amount <= 0) return null;
    return categories.first;
  }
}
