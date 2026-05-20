import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/shop_models.dart';
import '../theme/app_theme.dart';
import '../utils/mobile_invoice_pdf.dart';
import '../utils/money.dart';
import 'premium_surface.dart';

/// Full-screen bottom sheet — tax invoice preview (GST breakdown).
Future<void> showPremiumMobileInvoiceSheet(
  BuildContext context, {
  required List<MobileInvoiceLine> lines,
  required double subtotal,
  required double discount,
  required double gstRate,
  required double gstAmount,
  required double grandTotal,
  double paidCash = 0,
  double paidOnline = 0,
  double paidEmi = 0,
  double pendingAmount = 0,
  String? customerName,
  String? customerPhone,
  String? invoiceNo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.glassFill,
                  border: Border(
                    top: BorderSide(color: AppTheme.cardBorderLite, width: 1),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBorderLite,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: LinearGradient(
                                    colors: [
                                      AppTheme.accent,
                                      AppTheme.accentDeep,
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.accent.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.receipt_long_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SRI METRO MOBILES',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            letterSpacing: 2,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.textSecondaryLight,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tax invoice',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.5,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (invoiceNo != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Invoice # $invoiceNo',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: AppTheme.textSecondaryLight,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                          Text(
                            _formatDate(DateTime.now()),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: AppTheme.textSecondaryLight),
                          ),
                          if (customerName != null &&
                              customerName.trim().isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(
                              'Bill to',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 8),
                            PremiumSurface(
                              padding: const EdgeInsets.all(14),
                              radius: 14,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    customerName.trim(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  if (customerPhone != null &&
                                      customerPhone.trim().isNotEmpty)
                                    Text(
                                      customerPhone.trim(),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color:
                                                AppTheme.textSecondaryLight,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          Text(
                            'Line items',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 10),
                          ...lines.map((line) {
                            // Build meta string: brand · color · condition · IMEI1 · IMEI2
                            final meta = <String>[
                              if (line.brandName != null &&
                                  line.brandName!.trim().isNotEmpty)
                                line.brandName!.trim(),
                              if (line.color != null &&
                                  line.color!.trim().isNotEmpty)
                                line.color!.trim(),
                              if (line.phoneCondition == 'second_hand')
                                'Second-hand',
                              if (line.imei1 != null &&
                                  line.imei1!.trim().isNotEmpty)
                                'IMEI 1: ${line.imei1!.trim()}',
                              if (line.imei2 != null &&
                                  line.imei2!.trim().isNotEmpty)
                                'IMEI 2: ${line.imei2!.trim()}',
                            ].join('  ·  ');
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: PremiumSurface(
                                padding: const EdgeInsets.all(14),
                                radius: 14,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            line.productName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${line.quantity} × ${formatMoney(line.unitPrice)}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall
                                                ?.copyWith(
                                                  color: AppTheme
                                                      .textSecondaryLight,
                                                ),
                                          ),
                                          if (meta.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 5),
                                              child: Text(
                                                meta,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color: AppTheme
                                                          .textSecondaryLight,
                                                      fontFamily: 'monospace',
                                                      fontSize: 10.5,
                                                    ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      formatMoney(line.lineTotal),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                          PremiumSurface(
                            padding: const EdgeInsets.all(16),
                            radius: 16,
                            child: Column(
                              children: [
                                _InvRow(
                                  label: 'Taxable value (subtotal)',
                                  value: formatMoney(subtotal),
                                ),
                                const SizedBox(height: 8),
                                _InvRow(
                                  label:
                                      'GST (${(gstRate * 100).toStringAsFixed(0)}%)',
                                  value: formatMoney(gstAmount),
                                ),
                                if (discount > 0.005) ...[
                                  const SizedBox(height: 8),
                                  _InvRow(
                                    label: 'Total before discount',
                                    value: formatMoney(
                                      roundMoney(subtotal + gstAmount),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _InvRow(
                                    label: 'Discount (₹)',
                                    value: '−${formatMoney(discount)}',
                                    valueColor: AppTheme.expense,
                                  ),
                                ],
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Divider(height: 1),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      'Grand total',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      formatMoney(grandTotal),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.accentDeep,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (paidCash > 0.005 ||
                              paidOnline > 0.005 ||
                              paidEmi > 0.005) ...[
                            const SizedBox(height: 18),
                            Text(
                              'Payment',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 10),
                            PremiumSurface(
                              padding: const EdgeInsets.all(16),
                              radius: 16,
                              child: Column(
                                 crossAxisAlignment: CrossAxisAlignment.stretch,
                                 children: [
                                   if (paidEmi > 0.005) ...[
                                    _InvRow(
                                      label:
                                          'Initial / down payment (upfront)',
                                      value: formatMoney(
                                        roundMoney(paidCash + paidOnline),
                                      ),
                                    ),
                                    if (paidCash > 0.005) ...[
                                      const SizedBox(height: 8),
                                      _InvRow(
                                        label: '  Cash',
                                        value: formatMoney(paidCash),
                                      ),
                                    ],
                                    if (paidOnline > 0.005) ...[
                                      const SizedBox(height: 8),
                                      _InvRow(
                                        label: '  Online',
                                        value: formatMoney(paidOnline),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    _InvRow(
                                      label: 'EMI / finance',
                                      value: formatMoney(paidEmi),
                                      valueColor: AppTheme.accentDeep,
                                    ),
                                  ] else ...[
                                    if (paidCash > 0.005)
                                      _InvRow(
                                        label: 'Cash',
                                        value: formatMoney(paidCash),
                                      ),
                                    if (paidOnline > 0.005) ...[
                                      if (paidCash > 0.005)
                                        const SizedBox(height: 8),
                                      _InvRow(
                                        label: 'Online',
                                        value: formatMoney(paidOnline),
                                      ),
                                    ],
                                  ],
                                  if (pendingAmount > 0.005) ...[
                                    const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 10),
                                      child: Divider(height: 1),
                                    ),
                                    _InvRow(
                                      label: '⏳  Pending balance',
                                      value: formatMoney(pendingAmount),
                                      valueColor: const Color(0xFFF59E0B),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await shareMobileInvoicePdf(
                                      lines: lines,
                                      subtotal: subtotal,
                                      discount: discount,
                                      gstRate: gstRate,
                                      gstAmount: gstAmount,
                                      grandTotal: grandTotal,
                                      paidCash: paidCash,
                                      paidOnline: paidOnline,
                                      paidEmi: paidEmi,
                                      pendingAmount: pendingAmount,
                                      customerName: customerName,
                                      customerPhone: customerPhone,
                                      invoiceNo: invoiceNo,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.picture_as_pdf_outlined,
                                    size: 20,
                                  ),
                                  label: const Text('Download PDF'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () =>
                                      Navigator.of(context).pop(),
                                  child: const Text('Close'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

String _formatDate(DateTime d) {
  const w = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${w[d.weekday - 1]}, ${d.day} ${m[d.month - 1]} ${d.year}';
}

class _InvRow extends StatelessWidget {
  const _InvRow({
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
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: t.bodyMedium?.copyWith(
            color: AppTheme.textSecondaryLight,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: t.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor ?? AppTheme.textPrimaryLight,
          ),
        ),
      ],
    );
  }
}
