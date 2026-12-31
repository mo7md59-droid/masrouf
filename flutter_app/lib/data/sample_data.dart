import '../models/expense_category.dart';
import '../models/transaction_record.dart';

class SampleData {
  static const List<String> sampleSmsMessages = [
    'شراء\nبطاقة: 4821 مدى\nالمبلغ: 164.75 ر.س\nلدى: أسواق عبدالله العثيم\nفي: 2026-12-30 18:40',
    'شراء عبر Apple Pay بمبلغ 95.00 SAR من محطة ساسكو بطاقة 1024 في 2026/12/29',
    'سداد فاتورة\nالجهة: الشركة السعودية للكهرباء\nالمبلغ: 412.00 ر.س\nفي: 2026-12-28',
    'خصم بطاقة STC Pay مبلغ 58.50 ر.س لدى HungerStation في 2026/12/31 12:10',
  ];

  static List<TransactionRecord> buildSeedTransactions() {
    final now = DateTime.now();
    DateTime ago(int days, [int hour = 14, int minute = 30]) {
      final d = now.subtract(Duration(days: days));
      return DateTime(d.year, d.month, d.day, hour, minute);
    }

    return [
      TransactionRecord(
        id: 'seed_1',
        bank: 'الراجحي',
        merchant: 'أسواق عبدالله العثيم',
        amount: 215.40,
        type: TransactionType.expense,
        category: ExpenseCategoryId.grocery,
        date: ago(0, 11, 20),
        cardLast4: '4821',
        rawMessage: 'شراء عبر مدى 215.40 ر.س لدى أسواق عبدالله العثيم',
      ),
      TransactionRecord(
        id: 'seed_2',
        bank: 'الأهلي SNB',
        merchant: 'محطة الدريس للوقود',
        amount: 112.00,
        type: TransactionType.expense,
        category: ExpenseCategoryId.fuel,
        date: ago(1, 18, 45),
        cardLast4: '1024',
        rawMessage: 'شراء Apple Pay بمبلغ 112.00 SAR لدى محطة الدريس',
      ),
      TransactionRecord(
        id: 'seed_3',
        bank: 'الإنماء',
        merchant: 'الشركة السعودية للكهرباء',
        amount: 465.00,
        type: TransactionType.expense,
        category: ExpenseCategoryId.housing,
        date: ago(2, 9, 10),
        cardLast4: '7732',
        rawMessage: 'سداد فاتورة الكهرباء بمبلغ 465.00 ر.س',
      ),
      TransactionRecord(
        id: 'seed_4',
        bank: 'STC Pay',
        merchant: 'هنقرستيشن HungerStation',
        amount: 74.50,
        type: TransactionType.expense,
        category: ExpenseCategoryId.app,
        date: ago(2, 20, 15),
        cardLast4: '3301',
        rawMessage: 'خصم 74.50 ر.س لدى HungerStation',
      ),
      TransactionRecord(
        id: 'seed_5',
        bank: 'الراجحي',
        merchant: 'إيداع راتب / حوالة',
        amount: 12500.00,
        type: TransactionType.income,
        category: ExpenseCategoryId.other,
        date: ago(3, 8, 0),
        cardLast4: '4821',
        rawMessage: 'إيداع حوالة واردة 12,500.00 ر.س',
      ),
      TransactionRecord(
        id: 'seed_6',
        bank: 'الرياض',
        merchant: 'بنده هايبرماركت',
        amount: 318.25,
        type: TransactionType.expense,
        category: ExpenseCategoryId.grocery,
        date: ago(4, 15, 22),
        cardLast4: '9912',
        rawMessage: 'شراء 318.25 ر.س لدى بنده هايبرماركت',
      ),
      // Previous week records for report comparison
      TransactionRecord(
        id: 'seed_7',
        bank: 'الراجحي',
        merchant: 'إيجار شقة (تحويل)',
        amount: 2500.00,
        type: TransactionType.expense,
        category: ExpenseCategoryId.housing,
        date: ago(8, 10, 0),
        cardLast4: '4821',
        rawMessage: 'حوالة صادرة إيجار شقة بمبلغ 2500 ر.س',
      ),
      TransactionRecord(
        id: 'seed_8',
        bank: 'الأهلي SNB',
        merchant: 'محطة ساسكو',
        amount: 105.00,
        type: TransactionType.expense,
        category: ExpenseCategoryId.fuel,
        date: ago(9, 17, 30),
        cardLast4: '1024',
        rawMessage: 'شراء بمبلغ 105.00 SAR لدى ساسكو',
      ),
      TransactionRecord(
        id: 'seed_9',
        bank: 'STC Pay',
        merchant: 'أمازون السعودية',
        amount: 189.00,
        type: TransactionType.expense,
        category: ExpenseCategoryId.app,
        date: ago(10, 14, 12),
        cardLast4: '3301',
        rawMessage: 'خصم 189.00 ر.س لدى Amazon.sa',
      ),
    ];
  }
}
