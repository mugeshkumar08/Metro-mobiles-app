import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/mobile_invoice_pdf.dart';
import '../utils/mobile_sale_invoice.dart';
import '../utils/money.dart';
import '../utils/service_invoice_pdf.dart';
import '../utils/exchange_invoice_pdf.dart'; // Added
import 'edit_expense_dialog.dart';
import 'edit_mobile_sale_sheet.dart';
import 'edit_service_sale_dialog.dart';
import 'premium_mobile_invoice_sheet.dart';
import 'premium_service_invoice_sheet.dart';
import 'premium_exchange_invoice_sheet.dart'; // Added

Future<void> _openHistoryMobileInvoice(
  BuildContext context,
  SaleRecord sale,
) async {
  final data = buildMobileSaleInvoiceData(sale);
  if (data == null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invoice is only available for retail sales.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  await showPremiumMobileInvoiceSheet(
    context,
    lines: data.lines,
    subtotal: data.subtotal,
    discount: data.discount,
    gstRate: data.gstRate,
    gstAmount: data.gstAmount,
    grandTotal: data.grandTotal,
    paidCash: data.paidCash,
    paidOnline: data.paidOnline,
    paidEmi: data.paidEmi,
    pendingAmount: sale.pendingAmount,
    customerName: data.customerName,
    customerPhone: data.customerPhone,
    invoiceNo: data.invoiceNo,
  );
}

Future<bool> _confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            'Cancel',
            style: TextStyle(color: AppTheme.textSecondaryLight),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.expense,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return r == true;
}

Future<void> _handleEditSale(BuildContext context, SaleRecord sale) async {
  switch (sale.kind) {
    case SaleKind.mobile:
    case SaleKind.accessory:
      final ok = await showEditMobileSaleSheet(context, sale);
      if (ok && context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sale updated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    case SaleKind.service:
      final ok = await showEditServiceSaleDialog(context, sale);
      if (ok && context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Service sale updated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    case SaleKind.sparePart:
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Editing this sale type is not supported.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
  }
}

Future<void> _handleDeleteSale(BuildContext context, SaleRecord sale) async {
  final ok = await _confirmDelete(
    context,
    title: 'Delete sale?',
    message:
        'This removes the sale from records. Cash, online, EMI, and supplier totals will update to match.',
  );
  if (!ok || !context.mounted) return;
  await context.read<ShopStore>().deleteSale(sale.id);
  if (!context.mounted) return;
  Navigator.of(context).pop();
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Sale deleted'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<void> _handleEditExpense(
  BuildContext context,
  ExpenseRecord expense,
) async {
  final ok = await showEditExpenseDialog(context, expense);
  if (ok && context.mounted) {
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Expense updated'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

Future<void> _handleDeleteExpense(
  BuildContext context,
  ExpenseRecord expense,
) async {
  final ok = await _confirmDelete(
    context,
    title: 'Delete expense?',
    message:
        'This removes the expense. Cash and online balances will increase by the amounts that were recorded as paid out.',
  );
  if (!ok || !context.mounted) return;
  await context.read<ShopStore>().deleteExpense(expense.id);
  if (!context.mounted) return;
  Navigator.of(context).pop();
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Expense deleted'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

Future<void> _openHistoryServiceInvoice(
  BuildContext context,
  SaleRecord sale,
) async {
  final data = serviceInvoiceDataFromSale(sale);
  if (data == null) return;
  await showServiceInvoiceSheet(context, data: data);
}

Future<void> _downloadHistoryServiceInvoice(
  BuildContext context,
  SaleRecord sale,
) async {
  final data = serviceInvoiceDataFromSale(sale);
  if (data == null) return;
  await shareServiceInvoicePdf(
    description: data.description,
    totalAmount: data.totalAmount,
    paidCash: data.paidCash,
    paidOnline: data.paidOnline,
    customerName: data.customerName,
    customerPhone: data.customerPhone,
    customerAddress: data.customerAddress,
  );
}

Future<void> _downloadHistoryMobileInvoice(
  BuildContext context,
  SaleRecord sale,
) async {
  final data = buildMobileSaleInvoiceData(sale);
  if (data == null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Invoice is only available for retail sales.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  await shareMobileInvoicePdf(
    lines: data.lines,
    subtotal: data.subtotal,
    discount: data.discount,
    gstRate: data.gstRate,
    gstAmount: data.gstAmount,
    grandTotal: data.grandTotal,
    paidCash: data.paidCash,
    paidOnline: data.paidOnline,
    paidEmi: data.paidEmi,
    customerName: data.customerName,
    customerPhone: data.customerPhone,
    invoiceNo: data.invoiceNo,
  );
}

List<Widget> _mobileAccessoryDetailRows(SaleRecord sale, TextTheme t) {
  final lines = MobileInvoiceLine.decodeList(sale.invoiceLinesJson);
  if (lines.isEmpty) {
    return [
      _DetailRow(label: 'Product', value: sale.title, emphasis: true),
      if (sale.quantity != null)
        _DetailRow(label: 'Quantity', value: '${sale.quantity}'),
      if (sale.unitPrice != null)
        _DetailRow(
          label: 'Unit price',
          value: formatMoney(sale.unitPrice!),
        ),
      _DetailRow(
        label: 'Line total',
        value: formatMoney(sale.total),
        emphasis: true,
      ),
    ];
  }
  final subtotal = lines.fold<double>(
    0,
    (a, b) => a + roundMoney(b.quantity * b.unitPrice),
  );
  return [
    Text(
      'Line items',
      style: t.titleSmall?.copyWith(
        fontWeight: FontWeight.w900,
        color: AppTheme.textPrimaryLight,
      ),
    ),
    const SizedBox(height: 8),
    for (final line in lines)
      _DetailRow(
        label: line.productName,
        value:
            '${line.quantity} × ${formatMoney(line.unitPrice)} · ${formatMoney(roundMoney(line.quantity * line.unitPrice))}',
      ),
    const SizedBox(height: 8),
    _DetailRow(label: 'Subtotal', value: formatMoney(subtotal)),
    if (sale.gstRate > 0.005)
      _DetailRow(
        label: 'GST (${(sale.gstRate * 100).round()}%)',
        value: formatMoney(sale.gstAmount),
      ),
    if (sale.discountAmount > 0.005)
      _DetailRow(
        label: 'Discount (₹)',
        value: formatMoney(sale.discountAmount),
      ),
    _DetailRow(
      label: 'Grand total',
      value: formatMoney(sale.total),
      emphasis: true,
    ),
  ];
}

/// Opens a bottom sheet with full fields for a sale or expense.
void showHistoryDetail(BuildContext context, HistoryLine line) {
  final store = context.read<ShopStore>();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      if (line.kind == HistoryLineKind.sale) {
        final s = store.saleById(line.recordId);
        if (s == null) {
          return _MissingSheet(message: 'This sale could not be found.');
        }
        return _SheetScaffold(
          title: 'Sale details',
          accent: AppTheme.profit,
          icon: Icons.north_east_rounded,
          child: _SaleDetailBody(sale: s),
        );
      }
      final e = store.expenseById(line.recordId);
      if (e == null) {
        return _MissingSheet(message: 'This expense could not be found.');
      }
      return _SheetScaffold(
        title: 'Expense details',
        accent: AppTheme.expense,
        icon: Icons.south_west_rounded,
        child: _ExpenseDetailBody(expense: e),
      );
    },
  );
}

class _MissingSheet extends StatelessWidget {
  const _MissingSheet({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.glassFill,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1),
          ),
          child: Text(message, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({
    required this.title,
    required this.accent,
    required this.icon,
    required this.child,
  });

  final String title;
  final Color accent;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.58,
      minChildSize: 0.38,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.glassFill,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                border: Border.all(color: AppTheme.cardBorderLite, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 24,
                    offset: const Offset(0, -4),
                  ),
                ],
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: AppTheme.kpiIconFill(accent),
                            border: Border.all(
                              color: AppTheme.kpiIconBorder(accent),
                            ),
                          ),
                          child: Icon(icon, color: accent, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            title,
                            style: t.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                          style: IconButton.styleFrom(
                            foregroundColor: AppTheme.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      child: child,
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasis = false,
  });

  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: t.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: (emphasis ? t.titleMedium : t.bodyMedium)?.copyWith(
                fontWeight: emphasis ? FontWeight.w900 : FontWeight.w600,
                color: AppTheme.textPrimaryLight,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleDetailBody extends StatefulWidget {
  const _SaleDetailBody({required this.sale});
  final SaleRecord sale;
  @override
  State<_SaleDetailBody> createState() => _SaleDetailBodyState();
}

class _SaleDetailBodyState extends State<_SaleDetailBody> {
  final _cashCtrl = TextEditingController();
  final _onlineCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _cashCtrl.dispose();
    _onlineCtrl.dispose();
    super.dispose();
  }

  Future<void> _collectPayment(SaleRecord liveSale) async {
    final cash = double.tryParse(_cashCtrl.text.trim()) ?? 0;
    final online = double.tryParse(_onlineCtrl.text.trim()) ?? 0;
    final collecting = roundMoney(cash + online);
    if (collecting <= 0.005) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Enter cash or online amount to collect.'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    final maxPending = liveSale.pendingAmount;
    if (collecting > maxPending + 0.005) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Amount exceeds pending balance (${formatMoney(maxPending)}).'),
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _saving = true);
    await context.read<ShopStore>().collectRemainingPayment(
      saleId: liveSale.id, cash: cash, online: online,
    );
    if (!mounted) return;
    setState(() { _saving = false; _cashCtrl.clear(); _onlineCtrl.clear(); });
    final stillPending = roundMoney(maxPending - collecting);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(stillPending > 0.005
          ? 'Collected ${formatMoney(collecting)} · Still pending ${formatMoney(stillPending)}'
          : 'Payment fully collected ✓'),
      behavior: SnackBarBehavior.floating,
    ));
    if (stillPending <= 0.005 && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final liveSale = context.watch<ShopStore>().saleById(widget.sale.id) ?? widget.sale;
    final t = Theme.of(context).textTheme;
    final dt = DateFormat('EEEE, MMM d, y · h:mm a').format(liveSale.at);
    final kindLabel = switch (liveSale.kind) {
      SaleKind.mobile => 'Mobile',
      SaleKind.accessory => 'Accessories',
      SaleKind.sparePart => 'Spare part',
      SaleKind.service => 'Service',
    };
    final pending = liveSale.pendingAmount;
    final hasPending = pending > 0.005;
    const pendingColor = Color(0xFFF59E0B);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          dt,
          style: t.bodySmall?.copyWith(
            color: AppTheme.textSecondaryLight,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.brandTint,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1),
          ),
          child: Text(
            kindLabel,
            style: t.labelLarge?.copyWith(
              color: AppTheme.accentDeep,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (liveSale.customerName?.trim().isNotEmpty == true ||
            liveSale.customerPhone?.trim().isNotEmpty == true ||
            liveSale.customerAddress?.trim().isNotEmpty == true) ...[
          Text('Customer details',
            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: AppTheme.textPrimaryLight)),
          const SizedBox(height: 12),
          if (liveSale.customerName?.trim().isNotEmpty == true)
            _DetailRow(label: 'Name', value: liveSale.customerName!.trim()),
          if (liveSale.customerPhone?.trim().isNotEmpty == true)
            _DetailRow(label: 'Phone', value: liveSale.customerPhone!.trim()),
          if (liveSale.customerAddress?.trim().isNotEmpty == true)
            _DetailRow(label: 'Address', value: liveSale.customerAddress!.trim()),
          const SizedBox(height: 16),
        ],
        if (liveSale.kind == SaleKind.mobile || liveSale.kind == SaleKind.accessory) ...[
          ..._mobileAccessoryDetailRows(liveSale, t),
        ] else if (liveSale.kind == SaleKind.sparePart) ...[
          _DetailRow(label: 'Item', value: liveSale.title, emphasis: true),
          _DetailRow(label: 'Amount', value: formatMoney(liveSale.total), emphasis: true),
        ] else ...[
          if (liveSale.serviceMode != null)
            _DetailRow(
              label: 'Mode',
              value: liveSale.serviceMode == ServiceWorkMode.self ? 'Self' : 'Third party',
            ),
          if (liveSale.supplierName != null && liveSale.supplierName!.trim().isNotEmpty)
            _DetailRow(label: 'Supplier', value: liveSale.supplierName!.trim()),
          if (liveSale.supplierTotal > 0.005) ...[
            _DetailRow(label: 'Paid to supplier (total)', value: formatMoney(liveSale.supplierTotal)),
            if (liveSale.supplierPaidOnline.abs() > 0.005)
              _DetailRow(label: 'Supplier · online', value: formatMoney(liveSale.supplierPaidOnline)),
          ],
          _DetailRow(label: 'Service description', value: liveSale.title),
          _DetailRow(label: 'Total job amount', value: formatMoney(liveSale.total), emphasis: true),
        ],
        const SizedBox(height: 8),
        Text('Customer payment',
          style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: AppTheme.textPrimaryLight)),
        const SizedBox(height: 12),
        if ((liveSale.kind == SaleKind.mobile || liveSale.kind == SaleKind.accessory) && liveSale.paidEmi > 0.005)
          _DetailRow(label: 'Initial (upfront)', value: formatMoney(liveSale.paidCash + liveSale.paidOnline)),
        _DetailRow(label: 'Cash', value: formatMoney(liveSale.paidCash)),
        _DetailRow(label: 'Online', value: formatMoney(liveSale.paidOnline)),
        if (liveSale.paidEmi > 0.005)
          _DetailRow(label: 'EMI / finance', value: formatMoney(liveSale.paidEmi)),
        // ── Pending highlight ──────────────────────────────────────────
        if (hasPending) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: pendingColor.withValues(alpha: 0.10),
              border: Border.all(color: pendingColor.withValues(alpha: 0.40)),
            ),
            child: Row(children: [
              Icon(Icons.hourglass_bottom_rounded, size: 18, color: pendingColor),
              const SizedBox(width: 8),
              Text('Pending: ${formatMoney(pending)}',
                style: t.titleSmall?.copyWith(color: pendingColor, fontWeight: FontWeight.w800)),
            ]),
          ),
          const SizedBox(height: 14),
          // ── Collect remaining payment form ─────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: pendingColor.withValues(alpha: 0.07),
              border: Border.all(color: pendingColor.withValues(alpha: 0.35)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(Icons.payments_rounded, size: 20, color: pendingColor),
                const SizedBox(width: 8),
                Text('Collect remaining payment',
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: pendingColor)),
              ]),
              const SizedBox(height: 3),
              Text('Pending: ${formatMoney(pending)}',
                style: t.bodySmall?.copyWith(color: AppTheme.textSecondaryLight)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: TextField(
                  controller: _cashCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Cash (₹)',
                    prefixIcon: Icon(Icons.payments_outlined), isDense: true),
                  onChanged: (_) => setState(() {}),
                )),
                const SizedBox(width: 10),
                Expanded(child: TextField(
                  controller: _onlineCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Online (₹)',
                    prefixIcon: Icon(Icons.wifi_tethering_rounded), isDense: true),
                  onChanged: (_) => setState(() {}),
                )),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, children: [
                ActionChip(
                  avatar: const Icon(Icons.payments_outlined, size: 14),
                  label: Text('All cash · ${formatMoney(pending)}'),
                  onPressed: () => setState(() {
                    _cashCtrl.text = pending.toStringAsFixed(2);
                    _onlineCtrl.clear();
                  }),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                ActionChip(
                  avatar: const Icon(Icons.wifi_tethering_rounded, size: 14),
                  label: Text('All online · ${formatMoney(pending)}'),
                  onPressed: () => setState(() {
                    _onlineCtrl.text = pending.toStringAsFixed(2);
                    _cashCtrl.clear();
                  }),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
              ]),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saving ? null : () => _collectPayment(liveSale),
                icon: _saving
                    ? const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: const Text('Confirm collection'),
                style: FilledButton.styleFrom(
                  backgroundColor: pendingColor, foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _handleEditSale(context, liveSale),
            icon: const Icon(Icons.edit_outlined, size: 20),
            label: const Text('Edit'),
          )),
          const SizedBox(width: 12),
          Expanded(child: OutlinedButton.icon(
            onPressed: () => _handleDeleteSale(context, liveSale),
            icon: const Icon(Icons.delete_outline, size: 20),
            label: const Text('Delete'),
            style: OutlinedButton.styleFrom(foregroundColor: AppTheme.expense),
          )),
        ]),
        if (liveSale.kind == SaleKind.mobile || liveSale.kind == SaleKind.accessory) ...[
          const SizedBox(height: 20),
          Text('Invoice',
            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: AppTheme.textPrimaryLight)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _openHistoryMobileInvoice(context, liveSale),
              icon: const Icon(Icons.receipt_long_outlined, size: 20),
              label: const Text('View invoice'),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _downloadHistoryMobileInvoice(context, liveSale),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
              label: const Text('Download PDF'),
            )),
          ]),
        ],
        if (liveSale.kind == SaleKind.service) ...[
          const SizedBox(height: 20),
          Text('Invoice',
            style: t.titleSmall?.copyWith(fontWeight: FontWeight.w900, color: AppTheme.textPrimaryLight)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _openHistoryServiceInvoice(context, liveSale),
              icon: const Icon(Icons.receipt_long_outlined, size: 20),
              label: const Text('View invoice'),
            )),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(
              onPressed: () => _downloadHistoryServiceInvoice(context, liveSale),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
              label: const Text('Download PDF'),
            )),
          ]),
        ],
      ],
    );
  }
}


class _ExpenseDetailBody extends StatelessWidget {
  const _ExpenseDetailBody({required this.expense});

  final ExpenseRecord expense;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();

    // Look up the matching ExchangeRecord (created at the exact same second/timestamp)
    ExchangeRecord? exchange;
    for (final e in store.exchanges) {
      if (e.at.year == expense.at.year &&
          e.at.month == expense.at.month &&
          e.at.day == expense.at.day &&
          e.at.hour == expense.at.hour &&
          e.at.minute == expense.at.minute &&
          e.at.second == expense.at.second) {
        exchange = e;
        break;
      }
    }

    final t = Theme.of(context).textTheme;
    final dt = DateFormat('EEEE, MMM d, y · h:mm a').format(expense.at);
    final note = expense.note?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          dt,
          style: t.bodySmall?.copyWith(
            color: AppTheme.textSecondaryLight,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        _DetailRow(label: 'Category', value: expense.category, emphasis: true),
        if (note != null && note.isNotEmpty)
          _DetailRow(label: 'Note', value: note),
        const SizedBox(height: 8),
        Text(
          'Payment',
          style: t.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppTheme.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 12),
        _DetailRow(label: 'Cash', value: formatMoney(expense.paidCash)),
        _DetailRow(label: 'Online', value: formatMoney(expense.paidOnline)),
        if (expense.nonLiquidAmount != null && expense.nonLiquidAmount! > 0.005)
          _DetailRow(label: 'Trade-In Value (Non-Liquid)', value: formatMoney(expense.nonLiquidAmount!)),
        const Divider(height: 28),
        _DetailRow(
          label: 'Total',
          value: formatMoney(expense.amount),
          emphasis: true,
        ),
        if (exchange != null) ...[
          const SizedBox(height: 20),
          Text(
            'Received Device Details',
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 12),
          _DetailRow(label: 'Device Model', value: exchange.deviceModel, emphasis: true),
          _InvoiceRowForDetail(label: 'Color', value: exchange.deviceColor),
          _InvoiceRowForDetail(label: 'IMEI 1', value: exchange.imei1),
          _InvoiceRowForDetail(label: 'IMEI 2', value: exchange.imei2),
          _InvoiceRowForDetail(label: 'Customer Name', value: exchange.customerName),
          _InvoiceRowForDetail(label: 'Customer Phone', value: exchange.customerPhone),
          _InvoiceRowForDetail(label: 'ID Verification', value: '${exchange.idProofType} (${exchange.idProofNumber})'),
          if (exchange.notes != null && exchange.notes!.isNotEmpty)
            _InvoiceRowForDetail(label: 'Observations', value: exchange.notes!),
          const SizedBox(height: 20),
          Text(
            'Receipt & Invoice',
            style: t.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showPremiumExchangeInvoiceSheet(context, exchange!),
                  icon: const Icon(Icons.receipt_long_outlined, size: 20),
                  label: const Text('View Receipt'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await shareExchangeInvoicePdf(exchange!);
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                  label: const Text('Download PDF'),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _handleEditExpense(context, expense),
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: const Text('Edit'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _handleDeleteExpense(context, expense),
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.expense,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InvoiceRowForDetail extends StatelessWidget {
  const _InvoiceRowForDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: t.bodyMedium?.copyWith(
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: t.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
