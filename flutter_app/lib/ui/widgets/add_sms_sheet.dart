import 'package:material_ui/material_ui.dart';

import '../../data/sample_data.dart';
import '../../models/expense_category.dart';
import '../../models/transaction_record.dart';
import '../../services/sms_parser_service.dart';

class AddSmsSheet extends StatefulWidget {
  final SmsParserService parser;
  final void Function(TransactionRecord transaction) onSave;

  const AddSmsSheet({
    super.key,
    required this.parser,
    required this.onSave,
  });

  @override
  State<AddSmsSheet> createState() => _AddSmsSheetState();
}

class _AddSmsSheetState extends State<AddSmsSheet> {
  final TextEditingController _controller = TextEditingController();
  SmsParseResult? _preview;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _preview = value.trim().isEmpty ? null : widget.parser.parse(value);
    });
  }

  void _applySample(String sample) {
    _controller.text = sample;
    _onChanged(sample);
  }

  void _submit() {
    final res = widget.parser.parse(_controller.text);
    final tx = res.transaction;
    if (tx == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message ?? 'تعذر تحليل الرسالة')),
      );
      return;
    }
    widget.onSave(tx);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final colorScheme = Theme.of(context).colorScheme;
    final tx = _preview?.transaction;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.sms_rounded),
              const SizedBox(width: 8),
              const Text(
                'إضافة رسالة بنك جديدة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (var i = 0; i < SampleData.sampleSmsMessages.length; i++)
                ActionChip(
                  label: Text(['بقالة', 'بنزين', 'سكن', 'تطبيق'][i]),
                  onPressed: () => _applySample(SampleData.sampleSmsMessages[i]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            minLines: 3,
            maxLines: 5,
            onChanged: _onChanged,
            decoration: InputDecoration(
              hintText: 'الصق نص رسالة البنك هنا (عربي أو إنجليزي)...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_preview != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: tx == null
                  ? Text(
                      _preview!.message ?? 'لم يتم التعرف على المبلغ',
                      style: TextStyle(color: colorScheme.error),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tx.isIncome
                                  ? '💰 إيداع / دخل'
                                  : '${ExpenseCategory.byId(tx.category).emoji} ${ExpenseCategory.byId(tx.category).nameAr}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${tx.amount.toStringAsFixed(2)} ${tx.currency}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'التاجر: ${tx.merchant} • البنك: ${tx.bank}',
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: tx != null ? _submit : null,
            icon: const Icon(Icons.check_rounded),
            label: const Text('تحليل وحفظ الحركة'),
          ),
        ],
      ),
    );
  }
}
