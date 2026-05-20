import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../widgets/history_detail_sheet.dart';
import '../widgets/premium_surface.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'all'; // all, mobile, accessory, service, expense

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    var lines = store.todayHistory();

    // Filtering
    if (_filter != 'all') {
      lines = lines.where((l) {
        if (_filter == 'expense') return l.kind == HistoryLineKind.expense;
        if (l.kind == HistoryLineKind.expense) return false;
        if (_filter == 'mobile') return l.saleKind == SaleKind.mobile;
        if (_filter == 'accessory') return l.saleKind == SaleKind.accessory;
        if (_filter == 'service') return l.saleKind == SaleKind.service;
        return true;
      }).toList();
    }

    final subtitle = DateFormat('EEEE, MMM d').format(DateTime.now());
    final salesSum = store.todaySalesTotal();
    final expSum = store.todayExpenseTotal();
    final net = salesSum - expSum;
    final pendingToday = store.todayPendingAmount();
    final pendingAll = store.totalPendingAmount();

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
                  _HistoryPageHeader(subtitle: subtitle),
                  const SizedBox(height: 16),
                  _TodaySummaryStrip(
                    mobileTotal: store.todayMobileSalesTotal(),
                    accessoryTotal: store.todayAccessorySalesTotal(),
                    serviceTotal: store.todayServiceSalesTotal(),
                    expenseTotal: expSum,
                    net: net,
                    pendingToday: pendingToday,
                    pendingAll: pendingAll,
                  ),
                  const SizedBox(height: 16),
                  _HistoryFilterBar(
                    selected: _filter,
                    onChanged: (v) => setState(() => _filter = v),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => context.read<ShopStore>().reload(),
                      child: lines.isEmpty
                          ? CustomScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _EmptyHistoryState(),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: lines.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) {
                                final line = lines[i];
                                return _HistoryListTile(
                                  line: line,
                                  onTap: () => showHistoryDetail(context, line),
                                );
                              },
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

class _HistoryFilterBar extends StatelessWidget {
  const _HistoryFilterBar({required this.selected, required this.onChanged});
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(label: 'All', value: 'all', selected: selected == 'all', onTap: onChanged),
          const SizedBox(width: 8),
          _FilterChip(label: 'Mobile', value: 'mobile', selected: selected == 'mobile', onTap: onChanged),
          const SizedBox(width: 8),
          _FilterChip(label: 'Acc.', value: 'accessory', selected: selected == 'accessory', onTap: onChanged),
          const SizedBox(width: 8),
          _FilterChip(label: 'Service', value: 'service', selected: selected == 'service', onTap: onChanged),
          const SizedBox(width: 8),
          _FilterChip(label: 'Exp.', value: 'expense', selected: selected == 'expense', onTap: onChanged),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.value, required this.selected, required this.onTap});
  final String label;
  final String value;
  final bool selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(value),
      selectedColor: AppTheme.accent.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
        color: selected ? AppTheme.accentDeep : AppTheme.textSecondaryLight,
      ),
    );
  }
}

class _HistoryPageHeader extends StatelessWidget {
  const _HistoryPageHeader({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppTheme.brandTint,
            border: Border.all(color: AppTheme.kpiIconBorder(AppTheme.accent)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accent.withValues(alpha: 0.1),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.history_rounded,
            color: AppTheme.accentDeep,
            size: 28,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Today’s history',
                style: t.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: t.bodyMedium?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TodaySummaryStrip extends StatelessWidget {
  const _TodaySummaryStrip({
    required this.mobileTotal,
    required this.accessoryTotal,
    required this.serviceTotal,
    required this.expenseTotal,
    required this.net,
    required this.pendingToday,
    required this.pendingAll,
  });

  final double mobileTotal;
  final double accessoryTotal;
  final double serviceTotal;
  final double expenseTotal;
  final double net;
  final double pendingToday;
  final double pendingAll;

  @override
  Widget build(BuildContext context) {
    final hasPending = pendingAll > 0.005;
    return PremiumSurface(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      radius: 18,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 520;
              final chips = [
                _SummaryChip(
                  label: 'Mobile',
                  value: formatMoney(mobileTotal),
                  color: AppTheme.accentDeep,
                  icon: Icons.phone_android_rounded,
                ),
                _SummaryChip(
                  label: 'Acc.',
                  value: formatMoney(accessoryTotal),
                  color: Colors.purple,
                  icon: Icons.headphones_rounded,
                ),
                _SummaryChip(
                  label: 'Service',
                  value: formatMoney(serviceTotal),
                  color: AppTheme.profit,
                  icon: Icons.handyman_rounded,
                ),
                _SummaryChip(
                  label: 'Expenses',
                  value: formatMoney(expenseTotal),
                  color: AppTheme.expense,
                  icon: Icons.trending_down_rounded,
                ),
              ];
              if (narrow) {
                return Column(
                  children: [
                    for (var i = 0; i < chips.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      chips[i],
                    ],
                  ],
                );
              }
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final chip in chips)
                    SizedBox(width: (c.maxWidth - (narrow ? 0 : 10)) / (narrow ? 1 : 2) - 5, child: chip),
                ],
              );
            },
          ),
          // Pending amount row — only shown when there's outstanding balance.
          if (hasPending) ...[
            const SizedBox(height: 10),
            _PendingAmountBanner(
              pendingToday: pendingToday,
              pendingAll: pendingAll,
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingAmountBanner extends StatelessWidget {
  const _PendingAmountBanner({
    required this.pendingToday,
    required this.pendingAll,
  });

  final double pendingToday;
  final double pendingAll;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const color = Color(0xFFF59E0B); // amber warning
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_bottom_rounded, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending collection',
                  style: t.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 12,
                  children: [
                    Text(
                      'Today  ${formatMoney(pendingToday)}',
                      style: t.bodySmall?.copyWith(
                        color: AppTheme.textPrimaryLight,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'All time  ${formatMoney(pendingAll)}',
                      style: t.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppTheme.kpiIconFill(color).withValues(alpha: 0.65),
        border: Border.all(color: AppTheme.kpiIconBorder(color)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: t.labelMedium?.copyWith(
                    color: AppTheme.textSecondaryLight,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                    color: AppTheme.textPrimaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PremiumSurface(
      padding: const EdgeInsets.all(28),
      radius: 20,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_note_rounded,
                size: 52,
                color: AppTheme.textSecondaryLight.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 16),
              Text(
                'Nothing logged yet today',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Sales and expenses from today will show here. Tap any row (when listed) for full details.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryListTile extends StatelessWidget {
  const _HistoryListTile({required this.line, required this.onTap});

  final HistoryLine line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final time = DateFormat('h:mm a').format(line.at);
    final isSale = line.kind == HistoryLineKind.sale;
    final accent = isSale ? AppTheme.profit : AppTheme.expense;
    final hasPending = line.pendingAmount > 0.005;
    const pendingColor = Color(0xFFF59E0B);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: hasPending
                ? pendingColor.withValues(alpha: 0.04)
                : AppTheme.card,
            border: Border.all(
              color: hasPending
                  ? pendingColor.withValues(alpha: 0.45)
                  : AppTheme.cardBorderLite,
              width: hasPending ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppTheme.kpiIconFill(accent),
                    border: Border.all(color: AppTheme.kpiIconBorder(accent)),
                  ),
                  child: Icon(
                    isSale
                        ? Icons.north_east_rounded
                        : Icons.south_west_rounded,
                    color: accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        line.headline,
                        style: t.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        line.detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryLight,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        time,
                        style: t.labelMedium?.copyWith(
                          color: AppTheme.textSecondaryLight.withValues(
                            alpha: 0.85,
                          ),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isSale
                          ? '+${formatMoney(line.amount)}'
                          : '−${formatMoney(line.amount)}',
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                        color: accent,
                      ),
                    ),
                    // Pending badge.
                    if (hasPending) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: pendingColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: pendingColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.hourglass_bottom_rounded,
                              size: 11,
                              color: pendingColor,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              formatMoney(line.pendingAmount),
                              style: t.labelSmall?.copyWith(
                                color: pendingColor,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 6),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppTheme.textSecondaryLight.withValues(alpha: 0.5),
                        size: 22,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
