import 'expense_category.dart';

enum TransactionType { expense, income }

class TransactionRecord {
  final String id;
  final String bank;
  final String merchant;
  final double amount;
  final String currency;
  final TransactionType type;
  final ExpenseCategoryId category;
  final DateTime date;
  final String cardLast4;
  final String rawMessage;

  const TransactionRecord({
    required this.id,
    required this.bank,
    required this.merchant,
    required this.amount,
    this.currency = 'ر.س',
    required this.type,
    required this.category,
    required this.date,
    this.cardLast4 = '',
    required this.rawMessage,
  });

  bool get isExpense => type == TransactionType.expense;
  bool get isIncome => type == TransactionType.income;

  TransactionRecord copyWith({
    String? id,
    String? bank,
    String? merchant,
    double? amount,
    String? currency,
    TransactionType? type,
    ExpenseCategoryId? category,
    DateTime? date,
    String? cardLast4,
    String? rawMessage,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      bank: bank ?? this.bank,
      merchant: merchant ?? this.merchant,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      cardLast4: cardLast4 ?? this.cardLast4,
      rawMessage: rawMessage ?? this.rawMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bank': bank,
        'merchant': merchant,
        'amount': amount,
        'currency': currency,
        'type': type.name,
        'category': category.name,
        'date': date.toIso8601String(),
        'cardLast4': cardLast4,
        'rawMessage': rawMessage,
      };

  factory TransactionRecord.fromJson(Map<String, dynamic> json) {
    return TransactionRecord(
      id: json['id'] as String? ?? '',
      bank: json['bank'] as String? ?? 'بنك',
      merchant: json['merchant'] as String? ?? 'عملية',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'ر.س',
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      category: ExpenseCategory.fromKey(json['category'] as String?),
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      cardLast4: json['cardLast4'] as String? ?? '',
      rawMessage: json['rawMessage'] as String? ?? '',
    );
  }
}
