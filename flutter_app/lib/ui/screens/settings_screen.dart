import 'package:material_ui/material_ui.dart';

import '../../models/expense_category.dart';
import '../../services/classifier_service.dart';
import '../../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final ClassifierService classifier;
  final bool isAndroidSmsSupported;
  final Future<void> Function() onSyncAndroidSms;
  final Future<void> Function(AppSettings newSettings) onUpdateSettings;
  final Future<void> Function() onTestSaturdayNotification;
  final Future<void> Function(ExpenseCategoryId cat, String keyword) onAddRule;
  final Future<void> Function(ExpenseCategoryId cat, String keyword) onRemoveRule;
  final Future<void> Function() onRestoreSamples;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.classifier,
    required this.isAndroidSmsSupported,
    required this.onSyncAndroidSms,
    required this.onUpdateSettings,
    required this.onTestSaturdayNotification,
    required this.onAddRule,
    required this.onRemoveRule,
    required this.onRestoreSamples,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _keywordController = TextEditingController();
  ExpenseCategoryId _selectedRuleCategory = ExpenseCategoryId.grocery;

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: widget.settings.saturdayHour,
        minute: widget.settings.saturdayMinute,
      ),
    );
    if (picked == null) return;
    await widget.onUpdateSettings(
      AppSettings(
        saturdayReportEnabled: widget.settings.saturdayReportEnabled,
        saturdayHour: picked.hour,
        saturdayMinute: picked.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final rules = widget.classifier.rules;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Android / iOS SMS Guide
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ربط رسائل البنك (أندرويد وآيفون)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                if (widget.isAndroidSmsSupported) ...[
                  const Text(
                    'على أندرويد يمكنك مزامنة رسائل البنك تلقائياً من صندوق الوارد واستقبال الرسائل الجديدة محلياً على جهازك.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: widget.onSyncAndroidSms,
                    icon: const Icon(Icons.sync_rounded),
                    label: const Text('مزامنة رسائل البنك الآن (آخر 30 يوم)'),
                  ),
                ] else ...[
                  const Text(
                    'إعداد آيفون التلقائي عبر تطبيق «الاختصارات» (Shortcuts):',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '1) افتح تطبيق الاختصارات ← التحكم التلقائي ← +\n'
                    '2) اختر «رسالة» واكتب كلمات مثل: شراء أو خصم أو حوالة\n'
                    '3) أضف إجراء «فتح URL» بالرابط:\n'
                    '   masrouf://add?sms=[محتوى الرسالة]\n'
                    '4) فعّل «التشغيل فوراً» ليسجّل كل حركة تلقائياً.',
                    style: TextStyle(fontSize: 13, height: 1.55),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Saturday Notification Settings
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('إشعار تقرير يوم السبت'),
                subtitle: Text(
                  'يتكرر أسبوعياً كل سبت الساعة ${widget.settings.formattedTime}',
                ),
                value: widget.settings.saturdayReportEnabled,
                onChanged: (val) => widget.onUpdateSettings(
                  AppSettings(
                    saturdayReportEnabled: val,
                    saturdayHour: widget.settings.saturdayHour,
                    saturdayMinute: widget.settings.saturdayMinute,
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.schedule_rounded),
                title: const Text('وقت إشعار السبت'),
                trailing: Text(
                  widget.settings.formattedTime,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: _pickTime,
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications_active_rounded),
                title: const Text('تجربة إشعار التقرير الآن'),
                onTap: widget.onTestSaturdayNotification,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Custom Keyword Rules
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'قواعد التصنيف التلقائي',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _keywordController,
                        decoration: InputDecoration(
                          hintText: 'كلمة (مثلاً: الدريس، العثيم)',
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<ExpenseCategoryId>(
                      value: _selectedRuleCategory,
                      items: const [
                        ExpenseCategoryId.grocery,
                        ExpenseCategoryId.fuel,
                        ExpenseCategoryId.housing,
                        ExpenseCategoryId.app,
                      ]
                          .map(
                            (id) => DropdownMenuItem(
                              value: id,
                              child: Text(ExpenseCategory.byId(id).nameAr),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedRuleCategory = val);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final kw = _keywordController.text.trim();
                    if (kw.length < 2) return;
                    await widget.onAddRule(_selectedRuleCategory, kw);
                    _keywordController.clear();
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('إضافة قاعدة جديدة'),
                ),
                const SizedBox(height: 12),
                for (final id in const [
                  ExpenseCategoryId.grocery,
                  ExpenseCategoryId.fuel,
                  ExpenseCategoryId.housing,
                  ExpenseCategoryId.app,
                ]) ...[
                  Text(
                    '${ExpenseCategory.byId(id).emoji} ${ExpenseCategory.byId(id).nameAr}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: (rules[id] ?? const []).map((word) {
                      return InputChip(
                        label: Text(word, style: const TextStyle(fontSize: 12)),
                        onDeleted: () => widget.onRemoveRule(id, word),
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: widget.onRestoreSamples,
          icon: const Icon(Icons.restore_rounded),
          label: const Text('إعادة تحميل البيانات التجريبية'),
        ),
      ],
    );
  }
}
