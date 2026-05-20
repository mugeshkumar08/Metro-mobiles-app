import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/balance_sheet_pdf.dart';
import '../widgets/animated_greeting.dart';
import '../widgets/premium_surface.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showBalanceAdjustSheet(BuildContext context, String type, double currentValue) {
    final t = Theme.of(context).textTheme;
    final controller = TextEditingController(text: currentValue.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: AppTheme.cardBorderLite, width: 1),
            ),
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.textSecondaryLight.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        type == 'Cash'
                            ? Icons.account_balance_wallet_rounded
                            : Icons.wifi_tethering_rounded,
                        color: type == 'Cash' ? AppTheme.profit : AppTheme.accent,
                        size: 26,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Adjust $type Balance',
                        style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This updates the register offset to match your physical drawer/bank count. All transaction history is completely preserved.',
                    style: t.bodySmall?.copyWith(color: AppTheme.textSecondaryLight),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Current $type Balance (₹)',
                      prefixText: '₹ ',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Enter a valid amount';
                      final n = double.tryParse(v);
                      if (n == null) return 'Invalid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            if (formKey.currentState?.validate() ?? false) {
                              final newVal = double.parse(controller.text);
                              if (type == 'Cash') {
                                context.read<ShopStore>().adjustCashBalance(newVal);
                              } else {
                                context.read<ShopStore>().adjustOnlineBalance(newVal);
                              }
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('$type balance updated to ${formatMoney(newVal)}'),
                                  backgroundColor: AppTheme.profit,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: type == 'Cash' ? AppTheme.profit : AppTheme.accentDeep,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Update'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final cashIn = store.netCashBalance();
    final onlineIn = store.netOnlineBalance();
    final emiIn = store.todayEmiFromSales();
    final mobileSalesToday = store.todayMobileAccessorySalesTotal();
    final serviceSalesToday = store.todayServiceSalesTotal();
    final todaySalesAll = store.todaySalesTotal();
    final exp = store.todayExpenseTotal();
    final net = todaySalesAll - exp;
    final time = DateFormat('EEEE, MMM d').format(DateTime.now());

    return LayoutBuilder(
      builder: (context, c) {
        final pad = EdgeInsets.fromLTRB(
          c.maxWidth >= 900 ? 24 : 14,
          8,
          c.maxWidth >= 900 ? 24 : 14,
          22,
        );
        return RefreshIndicator(
          onRefresh: () => context.read<ShopStore>().reload(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: pad,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AnimatedGreeting(name: 'Ram Arjun'),
                    const SizedBox(height: 10),
                    _ProfitBalanceSheet(
                      mobileSales: store.todayMobileSalesTotal(),
                      accessorySales: store.todayAccessorySalesTotal(),
                      service: store.todayServiceSalesTotal(),
                      expenses: store.todayExpenseTotal(),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.88,
                      children: [
                        KpiTile(
                          title: 'Cash balance',
                          subtitle: 'All days · customer cash in − expenses',
                          value: formatMoney(cashIn),
                          icon: Icons.account_balance_wallet_rounded,
                          accentColor: AppTheme.profit,
                          onTap: () => _showBalanceAdjustSheet(context, 'Cash', cashIn),
                        ),
                        KpiTile(
                          title: 'Online balance',
                          subtitle: 'All days · customer online + EMI − online expenses',
                          value: formatMoney(onlineIn),
                          icon: Icons.wifi_tethering_rounded,
                          accentColor: AppTheme.accent,
                          onTap: () => _showBalanceAdjustSheet(context, 'Online', onlineIn),
                        ),
                        KpiTile(
                          title: 'Total Pending',
                          subtitle: 'All days · outstanding from customers',
                          value: formatMoney(store.totalPendingAmount()),
                          icon: Icons.hourglass_bottom_rounded,
                          accentColor: AppTheme.warning,
                        ),
                        KpiTile(
                          title: 'Today’s sales',
                          subtitle: 'Retail + Service · today',
                          value: formatMoney(todaySalesAll),
                          icon: Icons.trending_up_rounded,
                          accentColor: AppTheme.profit,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _DetailedBalanceSheet(store: store),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfitBalanceSheet extends StatelessWidget {
  const _ProfitBalanceSheet({
    required this.mobileSales,
    required this.accessorySales,
    required this.service,
    required this.expenses,
  });

  final double mobileSales;
  final double accessorySales;
  final double service;
  final double expenses;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final net = mobileSales + accessorySales + service - expenses;

    return PremiumSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.profit.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppTheme.profit.withValues(alpha: 0.2)),
            ),
            child: Text(
              'PROFIT',
              style: t.labelSmall?.copyWith(
                color: AppTheme.profit,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Profit balance sheet',
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            'Selected date range: product sales, service income, expenses, and resulting profit.',
            style: t.bodySmall?.copyWith(color: AppTheme.textSecondaryLight),
          ),
          const SizedBox(height: 24),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SheetStat(label: 'MOBILE', value: formatMoney(mobileSales)),
                const SizedBox(width: 32),
                _SheetStat(label: 'ACCESSORIES', value: formatMoney(accessorySales)),
                const SizedBox(width: 32),
                _SheetStat(label: 'SERVICE', value: formatMoney(service)),
                const SizedBox(width: 32),
                _SheetStat(label: 'EXPENSES', value: formatMoney(expenses)),
                const SizedBox(width: 32),
                _SheetStat(
                  label: 'TOTAL PROFIT (+/-)',
                  value: '${net >= 0 ? '+' : ''}${formatMoney(net)}',
                  valueColor: net >= 0 ? AppTheme.profit : AppTheme.expense,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetStat extends StatelessWidget {
  const _SheetStat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: t.labelSmall?.copyWith(
            color: AppTheme.textSecondaryLight,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: t.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            color: valueColor ?? AppTheme.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}

class _DetailedBalanceSheet extends StatelessWidget {
  const _DetailedBalanceSheet({required this.store});
  final ShopStore store;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final history = store.todayHistory();
    final items = history.toList();

    double totalMobile = 0;
    double totalAccessory = 0;
    double totalService = 0;
    double totalExp = 0;
    for (final h in items) {
      if (h.kind == HistoryLineKind.sale) {
        if (h.saleKind == SaleKind.service) {
          totalService += h.amount;
        } else if (h.saleKind == SaleKind.accessory) {
          totalAccessory += h.amount;
        } else {
          totalMobile += h.amount;
        }
      } else {
        totalExp += h.amount;
      }
    }

    return PremiumSurface(
      padding: const EdgeInsets.all(0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppTheme.accent.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    'DETAIL',
                    style: t.labelSmall?.copyWith(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Detailed balance sheet',
                        style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        shareBalanceSheetPdf(items);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        minimumSize: const Size(0, 32),
                      ),
                      child: const Text('Export PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Columns separate kind, line detail, and party (customer / supplier). Amounts sit only in the matching column.',
                  style: t.bodySmall?.copyWith(color: AppTheme.textSecondaryLight),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Wrap(
              spacing: 16,
              children: [
                Text('${items.length} lines', style: t.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
                _SummarySmall(label: 'Mobile', value: formatMoney(totalMobile), color: AppTheme.accentDeep),
                _SummarySmall(label: 'Acc.', value: formatMoney(totalAccessory), color: Colors.purple),
                _SummarySmall(label: 'Service', value: formatMoney(totalService), color: AppTheme.profit),
                _SummarySmall(label: 'Exp.', value: formatMoney(totalExp), color: AppTheme.expense),
              ],
            ),
          ),
          const Divider(height: 1),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: UnconstrainedBox(
              constrainedAxis: Axis.horizontal,
              alignment: Alignment.topLeft,
              child: DataTable(
                columnSpacing: 16,
                horizontalMargin: 20,
                headingRowHeight: 44,
                dataRowMinHeight: 48,
                dataRowMaxHeight: 64,
                headingTextStyle: t.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textSecondaryLight,
                  letterSpacing: 0.5,
                ),
                columns: const [
                  DataColumn(label: SizedBox(width: 86, child: Text('DATE'))),
                  DataColumn(label: SizedBox(width: 72, child: Text('KIND'))),
                  DataColumn(label: SizedBox(width: 140, child: Text('DETAIL'))),
                  DataColumn(label: SizedBox(width: 80, child: Text('PARTY'))),
                  DataColumn(label: SizedBox(width: 90, child: Text('MOBILE'))),
                  DataColumn(label: SizedBox(width: 72, child: Text('ACC.'))),
                  DataColumn(label: SizedBox(width: 90, child: Text('SERVICE'))),
                  DataColumn(label: SizedBox(width: 90, child: Text('EXPENSES'))),
                ],
                rows: items.map((h) {
                  final date = DateFormat('dd MMM yyyy').format(h.at);
                  final time = DateFormat('hh:mm a').format(h.at);

                  String kindLabel =
                      h.kind == HistoryLineKind.expense ? 'EXPENSE' : 'SALE';
                  if (h.kind == HistoryLineKind.sale) {
                    if (h.saleKind == SaleKind.service) {
                      kindLabel = 'SERVICE';
                    } else if (h.saleKind == SaleKind.accessory) {
                      kindLabel = 'ACCY';
                    } else {
                      kindLabel = 'MOBILE';
                    }
                  }

                  Color kindColor = AppTheme.profit;
                  if (h.kind == HistoryLineKind.expense)
                    kindColor = AppTheme.expense;
                  if (kindLabel == 'SERVICE') kindColor = AppTheme.warning;
                  if (kindLabel == 'ACCY') kindColor = Colors.purple;

                  final party = h.kind == HistoryLineKind.sale
                      ? (h.customerName ?? '—')
                      : 'Shop';

                  return DataRow(cells: [
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(date, style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                        Text(time, style: t.labelSmall?.copyWith(color: AppTheme.textSecondaryLight, fontSize: 9)),
                      ],
                    )),
                    DataCell(Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: kindColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(kindLabel, style: t.labelSmall?.copyWith(color: kindColor, fontWeight: FontWeight.w900, fontSize: 9)),
                    )),
                    DataCell(SizedBox(width: 140, child: Text(h.headline, style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis))),
                    DataCell(Text(party, style: t.bodySmall)),
                    DataCell(Text(h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.mobile ? formatMoney(h.amount) : '·', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700))),
                    DataCell(Text(h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.accessory ? formatMoney(h.amount) : '·', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: Colors.purple))),
                    DataCell(Text(h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.service ? formatMoney(h.amount) : '·', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.profit))),
                    DataCell(Text(h.kind == HistoryLineKind.expense ? formatMoney(h.amount) : '·', style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.expense))),
                  ]);
                }).toList(),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.expense.withValues(alpha: 0.05),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Expanded(child: Text('Net profit (Sales + Service – Expenses)', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
                Text(
                  formatMoney(totalMobile + totalAccessory + totalService - totalExp),
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900, color: AppTheme.expense),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummarySmall extends StatelessWidget {
  const _SummarySmall({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label ', style: t.labelMedium?.copyWith(color: AppTheme.textSecondaryLight)),
          TextSpan(text: value, style: t.labelMedium?.copyWith(fontWeight: FontWeight.w900, color: color)),
        ],
      ),
    );
  }
}
