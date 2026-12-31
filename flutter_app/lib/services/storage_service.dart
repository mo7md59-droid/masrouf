import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense_category.dart';
import '../models/transaction_record.dart';
import 'classifier_service.dart';

class AppSettings {
  final bool saturdayReportEnabled;
  final int saturdayHour;
  final int saturdayMinute;

  const AppSettings({
    this.saturdayReportEnabled = true,
    this.saturdayHour = 9,
    this.saturdayMinute = 0,
  });

  String get formattedTime =>
      '${saturdayHour.toString().padLeft(2, '0')}:${saturdayMinute.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'saturdayReportEnabled': saturdayReportEnabled,
        'saturdayHour': saturdayHour,
        'saturdayMinute': saturdayMinute,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      saturdayReportEnabled: json['saturdayReportEnabled'] as bool? ?? true,
      saturdayHour: json['saturdayHour'] as int? ?? 9,
      saturdayMinute: json['saturdayMinute'] as int? ?? 0,
    );
  }
}

/// 100% local on-device persistence using SharedPreferences.
class StorageService {
  static const _txKey = 'masrouf_transactions_v1';
  static const _rulesKey = 'masrouf_rules_v1';
  static const _settingsKey = 'masrouf_settings_v1';

  Future<List<TransactionRecord>> loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_txKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TransactionRecord.fromJson)
        .toList();
  }

  Future<void> saveTransactions(List<TransactionRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((t) => t.toJson()).toList());
    await prefs.setString(_txKey, encoded);
  }

  Future<Map<ExpenseCategoryId, List<String>>> loadRules() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_rulesKey);
    if (raw == null || raw.isEmpty) {
      return ExpenseCategory.defaultKeywords.map(
        (key, value) => MapEntry(key, List<String>.from(value)),
      );
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      return ExpenseCategory.defaultKeywords.map(
        (key, value) => MapEntry(key, List<String>.from(value)),
      );
    }
    return ClassifierService.fromJson(decoded);
  }

  Future<void> saveRules(ClassifierService classifier) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_rulesKey, jsonEncode(classifier.toJson()));
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return const AppSettings();
    return AppSettings.fromJson(decoded);
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
