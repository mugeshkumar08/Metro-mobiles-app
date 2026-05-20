import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

/// Returns `true` if the expense was updated.
Future<bool> showEditExpenseDialog(
  BuildContext context,
  ExpenseRecord expense,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _EditExpenseDialog(expense: expense),
  );
  return result == true;
}

class _EditExpenseDialog extends StatefulWidget {
  const _EditExpenseDialog({required this.expense});

  final ExpenseRecord expense;

  @override
  State<_EditExpenseDialog> createState() => _EditExpenseDialogState();
}

class _EditExpenseDialogState extends State<_EditExpenseDialog> {
  late final TextEditingController _category;
  late final TextEditingController _total;
  late final TextEditingController _cash;
  late final TextEditingController _online;
  late final TextEditingController _note;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _category = TextEditingController(text: e.category);
    _total = TextEditingController(text: e.amount.toStringAsFixed(2));
    _cash = TextEditingController(text: e.paidCash.toStringAsFixed(2));
    _online = TextEditingController(text: e.paidOnline.toStringAsFixed(2));
    _note = TextEditingController(text: e.note ?? '');
  }

  @override
  void dispose() {
    _category.dispose();
    _total.dispose();
    _cash.dispose();
    _online.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final total = roundMoney(parseMoneyInput(_total.text));
    final cash = roundMoney(parseMoneyInput(_cash.text));
    final online = roundMoney(parseMoneyInput(_online.text));
    if (!partSumMatchesTotal(cash, online, total)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Cash + online must equal ${formatMoney(total)}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final updated = ExpenseRecord(
      id: widget.expense.id,
      at: widget.expense.at,
      category: _category.text.trim(),
      paidCash: cash,
      paidOnline: online,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    await context.read<ShopStore>().updateExpense(updated);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  static final _moneyInput = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit expense'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _category,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _total,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: _moneyInput,
                decoration: const InputDecoration(
                  labelText: 'Total (₹)',
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n <= 0) return 'Enter amount';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cash,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: _moneyInput,
                      decoration: const InputDecoration(
                        labelText: 'Cash (₹)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _online,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: _moneyInput,
                      decoration: const InputDecoration(
                        labelText: 'Online (₹)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'Cancel',
            style: TextStyle(color: AppTheme.textSecondaryLight),
          ),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
