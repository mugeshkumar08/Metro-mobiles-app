import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/shop_models.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../utils/service_invoice_pdf.dart';
import 'premium_surface.dart';

/// Minimal service bill: Bill to, Service, Payment, Total.
class ServiceInvoiceViewData {
  const ServiceInvoiceViewData({
    required this.description,
    required this.totalAmount,
    required this.paidCash,
    required this.paidOnline,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
  });

  final String description;
  final double totalAmount;
  final double paidCash;
  final double paidOnline;
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;
}

ServiceInvoiceViewData? serviceInvoiceDataFromSale(SaleRecord sale) {
  if (sale.kind != SaleKind.service) return null;
  return ServiceInvoiceViewData(
    description: sale.title,
    totalAmount: sale.total,
    paidCash: sale.paidCash,
    paidOnline: sale.paidOnline,
    customerName: sale.customerName?.trim().isEmpty == true
        ? null
        : sale.customerName?.trim(),
    customerPhone: sale.customerPhone?.trim().isEmpty == true
        ? null
        : sale.customerPhone?.trim(),
    customerAddress: sale.customerAddress?.trim().isEmpty == true
        ? null
        : sale.customerAddress?.trim(),
  );
}

Future<void> showServiceInvoiceSheet(
  BuildContext context, {
  required ServiceInvoiceViewData data,
}) {
  final d = data;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.38,
        maxChildSize: 0.88,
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
                          Text(
                            'SRI METRO MOBILES',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textSecondaryLight,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Service bill',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                          ),
                          const SizedBox(height: 24),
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
                                if (d.customerName != null &&
                                    d.customerName!.trim().isNotEmpty)
                                  Text(
                                    d.customerName!.trim(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  )
                                else
                                  Text(
                                    '—',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: AppTheme.textSecondaryLight,
                                        ),
                                  ),
                                if (d.customerPhone != null &&
                                    d.customerPhone!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    d.customerPhone!.trim(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppTheme.textSecondaryLight,
                                        ),
                                  ),
                                ],
                                if (d.customerAddress != null &&
                                    d.customerAddress!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    d.customerAddress!.trim(),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: AppTheme.textSecondaryLight,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Service',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 8),
                          PremiumSurface(
                            padding: const EdgeInsets.all(14),
                            radius: 14,
                            child: Text(
                              d.description.trim(),
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(height: 1.35),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Payment',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 8),
                          PremiumSurface(
                            padding: const EdgeInsets.all(14),
                            radius: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (d.paidCash > 0.005)
                                  _PayLine(
                                    label: 'Cash',
                                    value: formatMoney(d.paidCash),
                                  ),
                                if (d.paidOnline > 0.005) ...[
                                  if (d.paidCash > 0.005)
                                    const SizedBox(height: 8),
                                  _PayLine(
                                    label: 'Online',
                                    value: formatMoney(d.paidOnline),
                                  ),
                                ],
                                if (d.paidCash <= 0.005 &&
                                    d.paidOnline <= 0.005)
                                  Text(
                                    '—',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyLarge
                                        ?.copyWith(
                                          color: AppTheme.textSecondaryLight,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          PremiumSurface(
                            padding: const EdgeInsets.all(16),
                            radius: 16,
                            child: Row(
                              children: [
                                Text(
                                  'Total amount',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                const Spacer(),
                                Text(
                                  formatMoney(d.totalAmount),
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
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await shareServiceInvoicePdf(
                                      description: d.description,
                                      totalAmount: d.totalAmount,
                                      paidCash: d.paidCash,
                                      paidOnline: d.paidOnline,
                                      customerName: d.customerName,
                                      customerPhone: d.customerPhone,
                                      customerAddress: d.customerAddress,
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

class _PayLine extends StatelessWidget {
  const _PayLine({required this.label, required this.value});

  final String label;
  final String value;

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
          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
