import 'package:flutter_test/flutter_test.dart';
import 'package:masrouf_tracker/models/expense_category.dart';
import 'package:masrouf_tracker/models/transaction_record.dart';
import 'package:masrouf_tracker/services/saturday_report_service.dart';

void main() {
  const service = SaturdayReportService();

  test('weekBounds runs from Sunday 00:00 to Saturday 23:59:59', () {
    // 2026-12-31 is Thursday
    final bounds = service.weekBounds(DateTime(2026, 12, 31, 14, 0));
    expect(bounds.start.weekday, DateTime.sunday);
    expect(bounds.start, DateTime(2026, 12, 27, 0, 0, 0));
    expect(bounds.end.weekday, DateTime.saturday);
    expect(bounds.end.year, 2027);
    expect(bounds.end.month, 1);
    expect(bounds.end.day, 2);
  });

  test('nextSaturdayAt selects upcoming Saturday at requested time', () {
    // Thursday Dec 31, 2026 -> Saturday Jan 2, 2027
    final next = service.nextSaturdayAt(
      DateTime(2026, 12, 31, 10, 0),
      hour: 9,
      minute: 0,
    );
    expect(next, DateTime(2027, 1, 2, 9, 0));

    // Saturday after 9 AM -> jumps to next Saturday
    final afterSat = service.nextSaturdayAt(
      DateTime(2027, 1, 2, 10, 0),
      hour: 9,
      minute: 0,
    );
    expect(afterSat, DateTime(2027, 1, 9, 9, 0));
  });

  test('buildReport calculates category totals, percentages, and week-over-week change', () {
    final txs = [
      TransactionRecord(
        id: '1',
        bank: 'الراجحي',
        merchant: 'العثيم',
        amount: 200,
        type: TransactionType.expense,
        category: ExpenseCategoryId.grocery,
        date: DateTime(2026, 12, 28, 12, 0),
        rawMessage: 'grocery',
      ),
      TransactionRecord(
        id: '2',
        bank: 'الأهلي SNB',
        merchant: 'الدريس',
        amount: 100,
        type: TransactionType.expense,
        category: ExpenseCategoryId.fuel,
        date: DateTime(2026, 12, 29, 12, 0),
        rawMessage: 'fuel',
      ),
      TransactionRecord(
        id: '3',
        bank: 'الإنماء',
        merchant: 'تطبيق جاهز',
        amount: 100,
        type: TransactionType.expense,
        category: ExpenseCategoryId.app,
        date: DateTime(2026, 12, 30, 12, 0),
        rawMessage: 'app',
      ),
      TransactionRecord(
        id: '4',
        bank: 'الراجحي',
        merchant: 'إيداع راتب',
        amount: 5000,
        type: TransactionType.income,
        category: ExpenseCategoryId.other,
        date: DateTime(2026, 12, 27, 9, 0),
        rawMessage: 'salary',
      ),
      // Previous week expense = 200
      TransactionRecord(
        id: '5',
        bank: 'الراجحي',
        merchant: 'بنده',
        amount: 200,
        type: TransactionType.expense,
        category: ExpenseCategoryId.grocery,
        date: DateTime(2026, 12, 22, 12, 0),
        rawMessage: 'prev grocery',
      ),
    ];

    final report = service.buildReport(txs, reference: DateTime(2026, 12, 31));
    expect(report.totalExpense, 400);
    expect(report.totalIncome, 5000);
    expect(report.previousWeekExpense, 200);
    expect(report.changePercent, 100.0);
    expect(report.topCategory?.category.id, ExpenseCategoryId.grocery);
    expect(report.topCategory?.percentage, 50.0);
    expect(report.biggestExpense?.merchant, 'العثيم');

    final share = service.formatShareText(report);
    expect(share, contains('تقرير السبت'));
    expect(share, contains('بقالة'));
    expect(share, contains('بنزين'));
    expect(share, contains('تطبيق'));
  });
}
