import '../models/expense_category.dart';

/// Classifies bank transaction text into grocery, fuel, housing, app, or other.
class ClassifierService {
  Map<ExpenseCategoryId, List<String>> _rules;

  ClassifierService({Map<ExpenseCategoryId, List<String>>? initialRules})
      : _rules = _cloneRules(initialRules ?? ExpenseCategory.defaultKeywords);

  static Map<ExpenseCategoryId, List<String>> _cloneRules(
    Map<ExpenseCategoryId, List<String>> source,
  ) {
    return {
      for (final id in [
        ExpenseCategoryId.grocery,
        ExpenseCategoryId.fuel,
        ExpenseCategoryId.housing,
        ExpenseCategoryId.app,
      ])
        id: List<String>.from(source[id] ?? const []),
    };
  }

  Map<ExpenseCategoryId, List<String>> get rules => _cloneRules(_rules);

  void replaceRules(Map<ExpenseCategoryId, List<String>> newRules) {
    _rules = _cloneRules(newRules);
  }

  bool _matchesKeyword(String normalizedText, String keyword) {
    final clean = keyword.trim().toLowerCase();
    if (clean.isEmpty) return false;
    final isAscii = RegExp(r'^[a-z0-9\s._-]+$').hasMatch(clean);
    if (isAscii) {
      final escaped = RegExp.escape(clean);
      return RegExp('(?<![a-z0-9])$escaped(?![a-z0-9])').hasMatch(normalizedText);
    }
    return normalizedText.contains(clean);
  }

  ExpenseCategoryId classify(String text) {
    final normalized = text.toLowerCase();
    for (final id in [
      ExpenseCategoryId.grocery,
      ExpenseCategoryId.fuel,
      ExpenseCategoryId.housing,
      ExpenseCategoryId.app,
    ]) {
      final keywords = _rules[id] ?? const [];
      for (final keyword in keywords) {
        if (_matchesKeyword(normalized, keyword)) {
          return id;
        }
      }
    }
    return ExpenseCategoryId.other;
  }

  /// Checks merchant name first so payment rails like "Apple Pay" in raw SMS text do not hijack the category.
  ExpenseCategoryId classifyMerchantFirst(String merchant, String rawText) {
    final fromMerchant = classify(merchant);
    if (fromMerchant != ExpenseCategoryId.other) return fromMerchant;
    final cleanedRaw = rawText
        .replaceAll(RegExp(r'apple\s*pay|google\s*pay|samsung\s*pay|mada\s*pay', caseSensitive: false), ' ');
    return classify(cleanedRaw);
  }

  /// Adds a keyword rule for a category if not already present. Returns true if added.
  bool addKeyword(ExpenseCategoryId category, String keyword) {
    if (category == ExpenseCategoryId.other) return false;
    final clean = keyword.trim();
    if (clean.length < 2) return false;

    // Remove duplicate from other categories so the latest rule wins cleanly.
    for (final entry in _rules.entries) {
      entry.value.removeWhere((k) => k.toLowerCase() == clean.toLowerCase());
    }
    _rules.putIfAbsent(category, () => []);
    _rules[category]!.add(clean);
    return true;
  }

  void removeKeyword(ExpenseCategoryId category, String keyword) {
    _rules[category]?.removeWhere((k) => k.toLowerCase() == keyword.toLowerCase());
  }

  Map<String, List<String>> toJson() {
    return {
      for (final entry in _rules.entries) entry.key.name: entry.value,
    };
  }

  static Map<ExpenseCategoryId, List<String>> fromJson(
    Map<String, dynamic> json,
  ) {
    final result = <ExpenseCategoryId, List<String>>{};
    for (final id in [
      ExpenseCategoryId.grocery,
      ExpenseCategoryId.fuel,
      ExpenseCategoryId.housing,
      ExpenseCategoryId.app,
    ]) {
      final raw = json[id.name];
      if (raw is List) {
        result[id] = raw.map((e) => e.toString()).toList();
      } else {
        result[id] = List<String>.from(ExpenseCategory.defaultKeywords[id] ?? []);
      }
    }
    return result;
  }
}
