import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../catalog/demo_suppliers.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../widgets/premium_surface.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final _category = TextEditingController();
  final _total = TextEditingController();
  final _cash = TextEditingController();
  final _online = TextEditingController();
  final _note = TextEditingController();
  final _supplierOtherName = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  /// `null` = general expense (not tagged to a sales supplier). Same ids as Sales → Service.
  String? _supplierId;

  static const _quick = ['Rent', 'Salary', 'Transport', 'Utilities', 'Stock'];

  double get _expenseTotal => double.tryParse(_total.text.trim()) ?? 0;

  void _rebudget() => setState(() {});

  String? _resolvedSupplierPayeeName() {
    if (_supplierId == null) return null;
    if (_supplierId == 'other') {
      final t = _supplierOtherName.text.trim();
      return t.isEmpty ? null : t;
    }
    return DemoSuppliers.byId(_supplierId)?.name;
  }

  void _onSupplierDropdownChanged(String? id) {
    setState(() {
      _supplierId = id;
      if (id != null && id != 'other') {
        final name = DemoSuppliers.byId(id)?.name;
        if (name != null) {
          _category.text = 'Supplier · $name';
        }
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _total.addListener(_rebudget);
    _cash.addListener(_rebudget);
    _online.addListener(_rebudget);
    _supplierOtherName.addListener(_rebudget);
  }

  @override
  void dispose() {
    _total.removeListener(_rebudget);
    _cash.removeListener(_rebudget);
    _online.removeListener(_rebudget);
    _supplierOtherName.removeListener(_rebudget);
    _category.dispose();
    _total.dispose();
    _cash.dispose();
    _online.dispose();
    _note.dispose();
    _supplierOtherName.dispose();
    super.dispose();
  }

  void _fillAllCash() {
    final t = _expenseTotal;
    if (t <= 0) return;
    setState(() {
      _cash.text = t.toStringAsFixed(2);
      _online.text = '0';
    });
  }

  void _fillAllOnline() {
    final t = _expenseTotal;
    if (t <= 0) return;
    setState(() {
      _cash.text = '0';
      _online.text = t.toStringAsFixed(2);
    });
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
    final payee = _resolvedSupplierPayeeName();
    if (_supplierId == 'other') {
      if (payee == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter the supplier name for “Other”.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    await context.read<ShopStore>().addExpenseWithSupplierAllocation(
      category: _category.text.trim(),
      paidCash: cash,
      paidOnline: online,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      supplierPayeeName: payee,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Expense saved · ${formatMoney(total)}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _category.clear();
    _total.clear();
    _cash.clear();
    _online.clear();
    _note.clear();
    _supplierOtherName.clear();
    setState(() {
      _supplierId = null;
    });
  }

  static final _moneyInput = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, c) {
        final pad = EdgeInsets.fromLTRB(
          c.maxWidth >= 900 ? 24 : 16,
          8,
          c.maxWidth >= 900 ? 24 : 16,
          20,
        );
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: Padding(
              padding: pad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ExpensePageHeader(t: t),
                  const SizedBox(height: 20),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => context.read<ShopStore>().reload(),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: PremiumSurface(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                          radius: 20,
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SectionLabel(
                                  title: 'Supplier (optional)',
                                  subtitle:
                                      'Same list as Sales → Service. Pick a supplier to pay pending bills and tag this expense.',
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String?>(
                                  key: ValueKey<String?>('supplier_pick_$_supplierId'),
                                  initialValue: _supplierId,
                                  decoration: const InputDecoration(
                                    labelText: 'Supplier / partner',
                                    prefixIcon: Icon(Icons.local_shipping_outlined),
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('General expense (no supplier)'),
                                    ),
                                    for (final o in DemoSuppliers.options)
                                      DropdownMenuItem<String?>(
                                        value: o.id,
                                        child: Text(
                                          o.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: _onSupplierDropdownChanged,
                                ),
                                if (_supplierId == 'other') ...[
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _supplierOtherName,
                                    textCapitalization: TextCapitalization.words,
                                    decoration: const InputDecoration(
                                      labelText: 'Supplier name',
                                      hintText: 'Who are you paying?',
                                    ),
                                  ),
                                ],
                                if (_supplierId != null) ...[
                                  const SizedBox(height: 12),
                                  Consumer<ShopStore>(
                                    builder: (context, store, _) {
                                      final name = _resolvedSupplierPayeeName();
                                      final pending = name == null
                                          ? 0.0
                                          : store.supplierOutstandingBalance(
                                              name,
                                            );
                                      return _SupplierOutstandingBanner(
                                        supplierLabel: name ?? '—',
                                        pending: pending,
                                      );
                                    },
                                  ),
                                ],
                                const SizedBox(height: 22),
                                _SectionLabel(
                                  title: 'Category',
                                  subtitle:
                                      'What you spent on — reduces today’s net on Home.',
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Quick tags',
                                  style: t.labelLarge?.copyWith(
                                    color: AppTheme.textSecondaryLight,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 10,
                                  children: [
                                    for (final q in _quick)
                                      ActionChip(
                                        label: Text(q),
                                        onPressed: () {
                                          _category.text = q;
                                          setState(() {});
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _category,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                    hintText: 'e.g. Rent',
                                    prefixIcon: Icon(
                                      Icons.label_outline_rounded,
                                    ),
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                      ? 'Enter a category'
                                      : null,
                                ),
                                const SizedBox(height: 22),
                                _SectionLabel(
                                  title: 'Amount',
                                  subtitle:
                                      'Enter the full expense, then split how it left your till.',
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _total,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: _moneyInput,
                                  decoration: const InputDecoration(
                                    labelText: 'Total expense (₹)',
                                    prefixIcon: Icon(
                                      Icons.receipt_long_outlined,
                                    ),
                                  ),
                                  validator: (v) {
                                    final n = double.tryParse(v?.trim() ?? '');
                                    if (n == null || n <= 0) {
                                      return 'Enter a positive total';
                                    }
                                    return null;
                                  },
                                ),
                                if (_expenseTotal > 0) ...[
                                  const SizedBox(height: 12),
                                  _ExpenseTotalBanner(amount: _expenseTotal),
                                ],
                                const SizedBox(height: 20),
                                _SectionLabel(
                                  title: 'Payment',
                                  subtitle:
                                      'Cash + online must match the total — same idea as Sales.',
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _cash,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: _moneyInput,
                                        decoration: const InputDecoration(
                                          labelText: 'Cash (₹)',
                                          prefixIcon: Icon(
                                            Icons.payments_rounded,
                                          ),
                                        ),
                                        validator: (v) {
                                          final s = v?.trim() ?? '';
                                          if (s.isEmpty) return null;
                                          final n = double.tryParse(s);
                                          if (n == null || n < 0) {
                                            return 'Enter a valid amount';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextFormField(
                                        controller: _online,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: _moneyInput,
                                        decoration: const InputDecoration(
                                          labelText: 'Online (₹)',
                                          prefixIcon: Icon(
                                            Icons.wifi_tethering_rounded,
                                          ),
                                        ),
                                        validator: (v) {
                                          final s = v?.trim() ?? '';
                                          if (s.isEmpty) return null;
                                          final n = double.tryParse(s);
                                          if (n == null || n < 0) {
                                            return 'Enter a valid amount';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _expenseTotal > 0
                                          ? _fillAllCash
                                          : null,
                                      icon: Icon(
                                        Icons.payments_rounded,
                                        size: 18,
                                        color: AppTheme.accentDeep,
                                      ),
                                      label: const Text('All cash'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.accentDeep,
                                        side: const BorderSide(
                                          color: AppTheme.cardBorderLite,
                                          width: 1,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _expenseTotal > 0
                                          ? _fillAllOnline
                                          : null,
                                      icon: Icon(
                                        Icons.wifi_tethering_rounded,
                                        size: 18,
                                        color: AppTheme.accentDeep,
                                      ),
                                      label: const Text('All online'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.accentDeep,
                                        side: const BorderSide(
                                          color: AppTheme.cardBorderLite,
                                          width: 1,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                TextFormField(
                                  controller: _note,
                                  maxLines: 3,
                                  decoration: const InputDecoration(
                                    labelText: 'Note (optional)',
                                    hintText: 'Invoice #, vendor, context…',
                                    alignLabelWithHint: true,
                                    prefixIcon: Icon(Icons.notes_rounded),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: FilledButton.icon(
                                    onPressed: _save,
                                    icon: const Icon(Icons.save_rounded),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 22,
                                        vertical: 14,
                                      ),
                                    ),
                                    label: const Text('Save expense'),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                PremiumSurface(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline_rounded,
                                        color: AppTheme.accent,
                                        size: 22,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'History shows today’s expenses with cash/online detail, next to today’s sales.',
                                          style: t.bodySmall?.copyWith(
                                            color: AppTheme.textSecondaryLight,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ExpensePageHeader extends StatelessWidget {
  const _ExpensePageHeader({required this.t});

  final TextTheme t;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppTheme.expenseTint,
            border: Border.all(color: AppTheme.kpiIconBorder(AppTheme.expense)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.expense.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.trending_down_rounded,
            color: AppTheme.expense,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Expenses',
                style: t.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Record operational spends — split cash and online like sales so your till stays clear.',
                style: t.bodyMedium?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: t.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimaryLight,
            letterSpacing: -0.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: t.bodySmall?.copyWith(
              color: AppTheme.textSecondaryLight,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}

class _SupplierOutstandingBanner extends StatelessWidget {
  const _SupplierOutstandingBanner({
    required this.supplierLabel,
    required this.pending,
  });

  final String supplierLabel;
  final double pending;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppTheme.accentDeep.withValues(alpha: 0.06),
        border: Border.all(color: AppTheme.cardBorderLite),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.pending_actions_outlined, color: AppTheme.accentDeep, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending for $supplierLabel',
                  style: t.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  pending > 0.005
                      ? '${formatMoney(pending)} recorded as unpaid on Service sales'
                      : 'No unpaid supplier balance from sales (or already settled).',
                  style: t.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryLight,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(pending),
            style: t.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTotalBanner extends StatelessWidget {
  const _ExpenseTotalBanner({required this.amount});

  final double amount;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.expenseTint, AppTheme.card],
        ),
        border: Border.all(color: AppTheme.cardBorderLite, width: 1),
      ),
      child: Row(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            color: AppTheme.expense,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Expense total',
              style: t.labelLarge?.copyWith(
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            formatMoney(amount),
            style: t.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              color: AppTheme.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }
}
