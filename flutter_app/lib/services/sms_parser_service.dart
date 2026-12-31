import 'dart:math';

import '../models/expense_category.dart';
import '../models/transaction_record.dart';
import 'classifier_service.dart';

class SmsParseResult {
  final TransactionRecord? transaction;
  final bool ignored;
  final String? message;

  const SmsParseResult({
    this.transaction,
    this.ignored = false,
    this.message,
  });
}

/// Parses Arabic and English bank SMS formats (tuned for Saudi banks).
class SmsParserService {
  final ClassifierService classifier;

  SmsParserService(this.classifier);

  static String normalizeDigits(String input) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final idx = arabicDigits.indexOf(ch);
      if (idx != -1) {
        buffer.write(idx);
      } else if (ch == '٬') {
        buffer.write(',');
      } else if (ch == '٫') {
        buffer.write('.');
      } else {
        buffer.write(ch);
      }
    }
    return buffer.toString();
  }

  SmsParseResult parse(String rawText, {String? sender, DateTime? fallbackDate}) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return const SmsParseResult(
        ignored: true,
        message: 'الرسالة فارغة.',
      );
    }

    final text = normalizeDigits(trimmed);

    // Filter out OTP / verification codes.
    final isOtp = RegExp(
      r'رمز التحقق|رمز التفعيل|كلمة مرور لمرة واحدة|\bOTP\b|verification code|one[- ]time password',
      caseSensitive: false,
    ).hasMatch(text);
    final hasTxVerb = RegExp(
      r'شراء|خصم|سداد|حوالة|إيداع|ايداع|purchase|debited|credited|deposit|paid',
      caseSensitive: false,
    ).hasMatch(text);
    if (isOtp && !hasTxVerb) {
      return const SmsParseResult(
        ignored: true,
        message: 'تم تجاهل رسالة رمز التحقق (OTP).',
      );
    }

    // Extract amount.
    double? amount;
    final amountPatterns = <RegExp>[
      RegExp(
        r'(?:المبلغ|مبلغ|بمبلغ|بـ|amount)[:\s]*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
        caseSensitive: false,
      ),
      RegExp(
        r'([0-9][0-9,]*(?:\.[0-9]{1,2})?)\s*(?:SAR|ر\.س|ريال)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:SAR|ر\.س|ريال)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in amountPatterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final rawNum = match.group(1)?.replaceAll(',', '');
        final parsed = double.tryParse(rawNum ?? '');
        if (parsed != null && parsed > 0) {
          amount = parsed;
          break;
        }
      }
    }

    if (amount == null) {
      return const SmsParseResult(
        ignored: true,
        message: 'لم يتم العثور على مبلغ واضح في نص الرسالة.',
      );
    }

    // Detect income vs expense.
    final incomeHint = RegExp(
      r'إيداع|ايداع|حوالة واردة|راتب|استرداد|deposit|credited|refund|received|salary',
      caseSensitive: false,
    ).hasMatch(text);
    final expenseHint = RegExp(
      r'شراء|خصم|سداد|حوالة صادرة|مدفوع|purchase|debit|debited|paid|pos|payment',
      caseSensitive: false,
    ).hasMatch(text);
    final type = (incomeHint && !expenseHint)
        ? TransactionType.income
        : TransactionType.expense;

    // Detect Saudi bank name from message or SMS sender.
    final combinedForBank = '${sender ?? ''} $text';
    final bank = _detectBank(combinedForBank);

    // Extract merchant / counterparty.
    final merchant = _extractMerchant(text, isIncome: type == TransactionType.income);

    // Extract last 4 card digits if present.
    final cardMatch = RegExp(
      r'(?:بطاقة|بطاقه|card|\*{2,})[:\s]*(\d{4})',
      caseSensitive: false,
    ).firstMatch(text);
    final cardLast4 = cardMatch?.group(1) ?? '';

    // Extract date if present.
    final txDate = _extractDate(text) ?? fallbackDate ?? DateTime.now();

    // Auto-classify expenses (merchant name checked first).
    final category = type == TransactionType.income
        ? ExpenseCategoryId.other
        : classifier.classifyMerchantFirst(merchant, text);

    final id = _generateId(trimmed, amount, txDate);

    return SmsParseResult(
      transaction: TransactionRecord(
        id: id,
        bank: bank,
        merchant: merchant,
        amount: amount,
        currency: 'ر.س',
        type: type,
        category: category,
        date: txDate,
        cardLast4: cardLast4,
        rawMessage: trimmed,
      ),
    );
  }

  String _detectBank(String text) {
    if (RegExp(r'الراجحي|rajhi', caseSensitive: false).hasMatch(text)) {
      return 'الراجحي';
    }
    if (RegExp(r'الأهلي|الاهلي|\bsnb\b|ncb|alahli', caseSensitive: false).hasMatch(text)) {
      return 'الأهلي SNB';
    }
    if (RegExp(r'الإنماء|الانماء|alinma', caseSensitive: false).hasMatch(text)) {
      return 'الإنماء';
    }
    if (RegExp(r'الرياض|riyad', caseSensitive: false).hasMatch(text)) {
      return 'الرياض';
    }
    if (RegExp(r'stc\s*pay|stc\s*bank', caseSensitive: false).hasMatch(text)) {
      return 'STC Pay';
    }
    if (RegExp(r'الأول|الاول|ساب|\bsab\b|sabb', caseSensitive: false).hasMatch(text)) {
      return 'الأول SAB';
    }
    if (RegExp(r'العربي|\banb\b', caseSensitive: false).hasMatch(text)) {
      return 'العربي ANB';
    }
    if (RegExp(r'urpay|يورباي', caseSensitive: false).hasMatch(text)) {
      return 'Urpay';
    }
    if (RegExp(r'barq|برق', caseSensitive: false).hasMatch(text)) {
      return 'برق';
    }
    return 'بنك';
  }

  String _extractMerchant(String text, {required bool isIncome}) {
    final patterns = <RegExp>[
      RegExp(
        r'(?:لدى|الجهة|تاجر|merchant)[:\s]+([^\n]+?)(?=\s+(?:في|بتاريخ|بطاقة|بطاقه|بمبلغ|مبلغ|on|card|date|at|\d{4}[\/-])|$|\n)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:من|at)[:\s]+([^\n]+?)(?=\s+(?:في|بتاريخ|بطاقة|بطاقه|بمبلغ|مبلغ|on|card|date|\d{4}[\/-])|$|\n)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        final candidate = (match.group(1) ?? '')
            .trim()
            .replaceAll(RegExp(r'[.،:؛]+$'), '');
        if (candidate.length >= 2 &&
            !RegExp(r'^(مدى|mada|apple pay|فيزا|visa)$', caseSensitive: false)
                .hasMatch(candidate)) {
          return candidate;
        }
      }
    }

    return isIncome ? 'إيداع / حوالة واردة' : 'عملية شراء';
  }

  DateTime? _extractDate(String text) {
    final ymd = RegExp(r'(\d{4})[\/-](\d{1,2})[\/-](\d{1,2})(?:\s+(\d{1,2}):(\d{2}))?')
        .firstMatch(text);
    if (ymd != null) {
      final year = int.tryParse(ymd.group(1)!);
      final month = int.tryParse(ymd.group(2)!);
      final day = int.tryParse(ymd.group(3)!);
      final hour = int.tryParse(ymd.group(4) ?? '') ?? 12;
      final minute = int.tryParse(ymd.group(5) ?? '') ?? 0;
      if (year != null && month != null && day != null && month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        return DateTime(year, month, day, hour, minute);
      }
    }
    return null;
  }

  String _generateId(String raw, double amount, DateTime date) {
    final hash = raw.hashCode.abs().toRadixString(36);
    final rand = Random().nextInt(9999).toRadixString(36);
    return 'tx_${date.millisecondsSinceEpoch}_${amount.toInt()}_${hash}_$rand';
  }
}
