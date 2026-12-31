import 'package:material_ui/material_ui.dart';

import '../../models/expense_category.dart';
import '../../models/transaction_record.dart';
import '../../services/saturday_report_service.dart';

class TransactionsScreen extends StatefulWidget {
  final List<TransactionRecord> transactions;
  final void Function(String id, ExpenseCategoryId newCategory) onReclassify;
  final void Function(String id) onDelete;

  const TransactionsScreen({
    super.key,
    required this.transactions,
    required this.onReclassify,
    required this.onDelete,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final SaturdayReportService _reportService = const SaturdayReportService();
  final TextEditingController _searchController = TextEditingController();
  ExpenseCategoryId? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = widget.transactions.where((tx) {
      if (_selectedCategory != null && tx.category != _selectedCategory) {
        return false;
      }
      if (query.isNotEmpty) {
        final hay = '${tx.merchant} ${tx.bank} ${tx.rawMessage}'.toLowerCase();
        if (!hay.contains(query)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'ابحث بالتاجر أو البنك أو نص الرسالة...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: FilterChip(
                  label: const Text('الكل'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              ...ExpenseCategory.all.map(
                (cat) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    label: Text('${cat.emoji} ${cat.nameAr}'),
                    selected: _selectedCategory == cat.id,
                    onSelected: (_) => setState(
                      () => _selectedCategory =
                          _selectedCategory == cat.id ? null : cat.id,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('لا توجد حركات مطابقة.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final tx = filtered[index];
                    final cat = ExpenseCategory.byId(tx.category);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: CircleAvatar(
                        backgroundColor: tx.isIncome
                            ? Colors.green.withValues(alpha: 0.15)
                            : cat.color.withValues(alpha: 0.15),
                        child: Icon(
                          tx.isIncome ? Icons.south_west_rounded : cat.icon,
                          color: tx.isIncome ? Colors.green : cat.color,
                        ),
                      ),
                      title: Text(
                        tx.merchant,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${tx.bank}${tx.cardLast4.isNotEmpty ? ' • ${tx.cardLast4}' : ''} • ${_reportService.formatShortDate(tx.date)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${tx.isIncome ? '+' : '-'}${tx.amount.toStringAsFixed(2)} ر.س',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: tx.isIncome ? Colors.green : null,
                                ),
                              ),
                              if (tx.isExpense)
                                Text(
                                  '${cat.emoji} ${cat.nameAr}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                            ],
                          ),
                          PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'delete') {
                                widget.onDelete(tx.id);
                              } else {
                                widget.onReclassify(
                                  tx.id,
                                  ExpenseCategory.fromKey(value),
                                );
                              }
                            },
                            itemBuilder: (_) => [
                              if (tx.isExpense)
                                ...ExpenseCategory.all.map(
                                  (c) => PopupMenuItem<String>(
                                    value: c.id.name,
                                    child: Text('تصنيف: ${c.emoji} ${c.nameAr}'),
                                  ),
                                ),
                              const PopupMenuDivider(),
                              const PopupMenuItem<String>(
                                value: 'delete',
                                child: Text(
                                  'حذف الحركة',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
