import 'package:flutter_test/flutter_test.dart';
import 'package:masrouf_tracker/models/expense_category.dart';
import 'package:masrouf_tracker/models/transaction_record.dart';
import 'package:masrouf_tracker/services/classifier_service.dart';
import 'package:masrouf_tracker/services/sms_parser_service.dart';

void main() {
  late ClassifierService classifier;
  late SmsParserService parser;

  setUp(() {
    classifier = ClassifierService();
    parser = SmsParserService(classifier);
  });

  test('parses Al Rajhi grocery SMS and classifies as بقالة', () {
    const sms =
        'شراء\nبطاقة: 4821 مدى\nالمبلغ: 164.75 ر.س\nلدى: أسواق عبدالله العثيم\nفي: 2026-12-30 18:40';
    final res = parser.parse(sms, sender: 'AlRajhiBank');
    expect(res.ignored, isFalse);
    expect(res.transaction, isNotNull);
    final tx = res.transaction!;
    expect(tx.bank, 'الراجحي');
    expect(tx.amount, 164.75);
    expect(tx.type, TransactionType.expense);
    expect(tx.category, ExpenseCategoryId.grocery);
    expect(tx.cardLast4, '4821');
    expect(tx.merchant, contains('العثيم'));
  });

  test('parses SNB Apple Pay fuel SMS and classifies as بنزين', () {
    const sms =
        'شراء عبر Apple Pay بمبلغ 95.00 SAR من محطة ساسكو بطاقة 1024 في 2026/12/29';
    final res = parser.parse(sms, sender: 'SNB');
    final tx = res.transaction!;
    expect(tx.bank, 'الأهلي SNB');
    expect(tx.amount, 95.0);
    expect(tx.category, ExpenseCategoryId.fuel);
    expect(tx.cardLast4, '1024');
  });

  test('parses housing electricity bill and classifies as سكن', () {
    const sms = 'سداد فاتورة\nالجهة: الشركة السعودية للكهرباء\nالمبلغ: 412.00 ر.س\nفي: 2026-12-28';
    final res = parser.parse(sms, sender: 'Alinma');
    final tx = res.transaction!;
    expect(tx.bank, 'الإنماء');
    expect(tx.amount, 412.0);
    expect(tx.category, ExpenseCategoryId.housing);
  });

  test('parses STC Pay delivery app SMS and classifies as تطبيق', () {
    const sms = 'خصم بطاقة STC Pay مبلغ 58.50 ر.س لدى HungerStation في 2026/12/31 12:10';
    final res = parser.parse(sms);
    final tx = res.transaction!;
    expect(tx.bank, 'STC Pay');
    expect(tx.amount, 58.5);
    expect(tx.category, ExpenseCategoryId.app);
  });

  test('normalizes Arabic-Indic digits properly', () {
    const sms = 'شراء بمبلغ ١٢٠٫٥٠ ر.س لدى بقالة الحي';
    final res = parser.parse(sms);
    expect(res.transaction?.amount, 120.5);
    expect(res.transaction?.category, ExpenseCategoryId.grocery);
  });

  test('detects income deposit correctly', () {
    const sms = 'إيداع حوالة واردة بمبلغ 12,500.00 ر.س في حسابك لدى الراجحي';
    final res = parser.parse(sms);
    expect(res.transaction?.type, TransactionType.income);
    expect(res.transaction?.amount, 12500.0);
  });

  test('ignores OTP verification messages', () {
    const sms = 'رمز التحقق للدخول: 482910 لا تشارك الرمز مع أحد.';
    final res = parser.parse(sms);
    expect(res.ignored, isTrue);
    expect(res.transaction, isNull);
  });

  test('supports adding custom classification keywords', () {
    classifier.addKeyword(ExpenseCategoryId.fuel, 'محطتي الخاصة');
    const sms = 'شراء بمبلغ 80.00 ر.س لدى محطتي الخاصة';
    final res = parser.parse(sms);
    expect(res.transaction?.category, ExpenseCategoryId.fuel);
  });
}
