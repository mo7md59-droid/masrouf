import 'package:material_ui/material_ui.dart';

import 'data/sample_data.dart';
import 'models/expense_category.dart';
import 'models/transaction_record.dart';
import 'services/classifier_service.dart';
import 'services/notification_service.dart';
import 'services/saturday_report_service.dart';
import 'services/sms_parser_service.dart';
import 'services/sms_platform_service.dart';
import 'services/storage_service.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/saturday_report_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/transactions_screen.dart';
import 'ui/widgets/add_sms_sheet.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MasroufApp());
}

class MasroufApp extends StatelessWidget {
  const MasroufApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مصروفي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: .fromSeed(seedColor: const Color(0xFF0F766E)),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: .fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const MasroufHomeShell(),
    );
  }
}

class MasroufHomeShell extends StatefulWidget {
  const MasroufHomeShell({super.key});

  @override
  State<MasroufHomeShell> createState() => _MasroufHomeShellState();
}

class _MasroufHomeShellState extends State<MasroufHomeShell> {
  final StorageService _storage = StorageService();
  final SmsPlatformService _platformSms = SmsPlatformService();
  final NotificationService _notifications = NotificationService();
  final SaturdayReportService _reportService = const SaturdayReportService();

  late ClassifierService _classifier;
  late SmsParserService _parser;

  List<TransactionRecord> _transactions = [];
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _classifier = ClassifierService();
    _parser = SmsParserService(_classifier);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final loadedRules = await _storage.loadRules();
      final loadedTx = await _storage.loadTransactions();
      final loadedSettings = await _storage.loadSettings();

      _classifier.replaceRules(loadedRules);
      _settings = loadedSettings;
      _transactions =
          loadedTx.isEmpty ? SampleData.buildSeedTransactions() : loadedTx;

      if (loadedTx.isEmpty) {
        await _storage.saveTransactions(_transactions);
      }

      _platformSms.setIncomingSmsListener(_handleIncomingRawSms);

      await _notifications.initialize(
        onNotificationTap: (payload) {
          if (payload == 'saturday_report' && mounted) {
            setState(() => _selectedIndex = 1);
          }
        },
      );

      await _notifications.scheduleWeeklySaturdayReport(
        enabled: _settings.saturdayReportEnabled,
        hour: _settings.saturdayHour,
        minute: _settings.saturdayMinute,
      );

      // Handle any SMS passed via iOS Shortcuts or Android deep link on launch.
      final initialShared = await _platformSms.consumeInitialSharedSms();
      if (initialShared != null && initialShared.trim().isNotEmpty) {
        await _handleIncomingRawSms(
          RawSmsMessage(
            sender: 'Shortcut',
            body: initialShared,
            date: DateTime.now(),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _handleIncomingRawSms(RawSmsMessage sms) async {
    final parsed = _parser.parse(
      sms.body,
      sender: sms.sender,
      fallbackDate: sms.date,
    );
    final tx = parsed.transaction;
    if (tx == null) return;

    final duplicate = _transactions.any((t) => t.rawMessage == tx.rawMessage);
    if (duplicate) return;

    setState(() => _transactions.insert(0, tx));
    await _storage.saveTransactions(_transactions);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تسجيل ${tx.amount.toStringAsFixed(2)} ر.س (${ExpenseCategory.byId(tx.category).nameAr})',
          ),
        ),
      );
    }
  }

  Future<void> _addTransaction(TransactionRecord tx) async {
    setState(() => _transactions.insert(0, tx));
    await _storage.saveTransactions(_transactions);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تمت إضافة ${tx.merchant} ضمن تصنيف «${ExpenseCategory.byId(tx.category).nameAr}»',
          ),
        ),
      );
    }
  }

  Future<void> _reclassify(String id, ExpenseCategoryId newCategory) async {
    final idx = _transactions.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final current = _transactions[idx];
    final updated = current.copyWith(category: newCategory);

    // Learn merchant's first significant word as a future rule.
    final firstWord = current.merchant.split(RegExp(r'\s+')).first.trim();
    if (newCategory != ExpenseCategoryId.other && firstWord.length >= 3) {
      _classifier.addKeyword(newCategory, firstWord);
      await _storage.saveRules(_classifier);
    }

    setState(() => _transactions[idx] = updated);
    await _storage.saveTransactions(_transactions);
  }

  Future<void> _deleteTransaction(String id) async {
    setState(() => _transactions.removeWhere((t) => t.id == id));
    await _storage.saveTransactions(_transactions);
  }

  Future<void> _syncAndroidSms() async {
    final granted = await _platformSms.hasSmsPermission() ||
        await _platformSms.requestSmsPermission();
    if (!granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('يرجى منح صلاحية قراءة الرسائل لمزامنة البنك')),
        );
      }
      return;
    }

    final messages = await _platformSms.readRecentSms(days: 30);
    var added = 0;
    for (final sms in messages) {
      final res = _parser.parse(sms.body, sender: sms.sender, fallbackDate: sms.date);
      final tx = res.transaction;
      if (tx == null) continue;
      if (_transactions.any((existing) => existing.rawMessage == tx.rawMessage)) {
        continue;
      }
      _transactions.add(tx);
      added++;
    }
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    await _storage.saveTransactions(_transactions);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم استيراد $added حركة جديدة من رسائل الجوال')),
      );
    }
  }

  Future<void> _updateSettings(AppSettings newSettings) async {
    setState(() => _settings = newSettings);
    await _storage.saveSettings(newSettings);
    await _notifications.scheduleWeeklySaturdayReport(
      enabled: newSettings.saturdayReportEnabled,
      hour: newSettings.saturdayHour,
      minute: newSettings.saturdayMinute,
    );
  }

  Future<void> _openAddSmsSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AddSmsSheet(
          parser: _parser,
          onSave: _addTransaction,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final weekReport = _reportService.buildReport(
      _transactions,
      reference: DateTime.now(),
    );

    final titles = [
      'مصروفي',
      'تقرير السبت',
      'كل الحركات',
      'الإعدادات والقواعد',
    ];

    final pages = [
      HomeScreen(
        currentWeekReport: weekReport,
        recentTransactions: _transactions,
        settings: _settings,
        onOpenReport: () => setState(() => _selectedIndex = 1),
        onOpenTransactions: () => setState(() => _selectedIndex = 2),
        onOpenAddSms: _openAddSmsSheet,
      ),
      SaturdayReportScreen(transactions: _transactions),
      TransactionsScreen(
        transactions: _transactions,
        onReclassify: _reclassify,
        onDelete: _deleteTransaction,
      ),
      SettingsScreen(
        settings: _settings,
        classifier: _classifier,
        isAndroidSmsSupported: _platformSms.supportsDirectSmsRead,
        onSyncAndroidSms: _syncAndroidSms,
        onUpdateSettings: _updateSettings,
        onTestSaturdayNotification: () async {
          final messenger = ScaffoldMessenger.of(context);
          await _notifications.showInstantPreviewNotification(
            totalExpense: weekReport.totalExpense,
            txCount: weekReport.transactions.length,
          );
          if (mounted) {
            messenger.showSnackBar(
              const SnackBar(content: Text('تم إرسال إشعار تجربة لتقرير السبت')),
            );
          }
        },
        onAddRule: (cat, kw) async {
          _classifier.addKeyword(cat, kw);
          await _storage.saveRules(_classifier);
          if (mounted) setState(() {});
        },
        onRemoveRule: (cat, kw) async {
          _classifier.removeKeyword(cat, kw);
          await _storage.saveRules(_classifier);
          if (mounted) setState(() {});
        },
        onRestoreSamples: () async {
          final messenger = ScaffoldMessenger.of(context);
          _transactions = SampleData.buildSeedTransactions();
          await _storage.saveTransactions(_transactions);
          if (mounted) {
            setState(() {});
            messenger.showSnackBar(
              const SnackBar(content: Text('تمت إعادة تحميل البيانات التجريبية')),
            );
          }
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (_platformSms.supportsDirectSmsRead)
            IconButton(
              tooltip: 'مزامنة رسائل أندرويد',
              onPressed: _syncAndroidSms,
              icon: const Icon(Icons.sync_rounded),
            ),
        ],
      ),
      body: pages[_selectedIndex],
      floatingActionButton: _selectedIndex == 0 || _selectedIndex == 2
          ? FloatingActionButton.extended(
              onPressed: _openAddSmsSheet,
              icon: const Icon(Icons.add_comment_rounded),
              label: const Text('إضافة رسالة'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'تقرير السبت',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'الحركات',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'الإعدادات',
          ),
        ],
      ),
    );
  }
}
