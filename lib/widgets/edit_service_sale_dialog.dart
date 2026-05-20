import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../catalog/demo_suppliers.dart';
import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';

String? _validateCustomerName(String? v) {
  if (v == null || v.trim().isEmpty) return 'Enter customer name';
  return null;
}

String? _validateCustomerPhone(String? v) {
  final raw = v?.trim() ?? '';
  if (raw.isEmpty) return 'Enter phone number';
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return 'Enter at least 10 digits';
  if (digits.length > 15) return 'Too many digits';
  return null;
}

String _digitsOnlyPhone(String raw) => raw.replaceAll(RegExp(r'\D'), '');

String _supplierIdFromSale(SaleRecord sale) {
  final name = sale.supplierName?.trim() ?? '';
  if (name.isEmpty) return DemoSuppliers.options.first.id;
  for (final o in DemoSuppliers.options) {
    if (o.id != 'other' && o.name == name) return o.id;
  }
  return 'other';
}

Future<bool> showEditServiceSaleDialog(
  BuildContext context,
  SaleRecord sale,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _EditServiceSaleDialog(sale: sale),
  );
  return result == true;
}

class _EditServiceSaleDialog extends StatefulWidget {
  const _EditServiceSaleDialog({required this.sale});

  final SaleRecord sale;

  @override
  State<_EditServiceSaleDialog> createState() => _EditServiceSaleDialogState();
}

class _EditServiceSaleDialogState extends State<_EditServiceSaleDialog> {
  late final TextEditingController _desc;
  late final TextEditingController _supplierOther;
  late final TextEditingController _supplierAmount;
  late final TextEditingController _jobTotal;
  late final TextEditingController _cash;
  late final TextEditingController _online;
  late final TextEditingController _customerName;
  late final TextEditingController _customerPhone;
  late final TextEditingController _customerAddress;
  late ServiceWorkMode _mode;
  late String _supplierId;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final s = widget.sale;
    _desc = TextEditingController(text: s.title);
    _supplierOther = TextEditingController();
    _supplierId = _supplierIdFromSale(s);
    if (_supplierId == 'other') {
      _supplierOther.text = s.supplierName?.trim() ?? '';
    }
    _supplierAmount = TextEditingController(
      text: s.supplierTotal > 0 ? s.supplierTotal.toStringAsFixed(2) : '',
    );
    _jobTotal = TextEditingController(text: s.total.toStringAsFixed(2));
    _cash = TextEditingController(text: s.paidCash.toStringAsFixed(2));
    _online = TextEditingController(text: s.paidOnline.toStringAsFixed(2));
    _customerName = TextEditingController(text: s.customerName ?? '');
    _customerPhone = TextEditingController(text: s.customerPhone ?? '');
    _customerAddress = TextEditingController(text: s.customerAddress ?? '');
    _mode = s.serviceMode ?? ServiceWorkMode.self;
  }

  @override
  void dispose() {
    _desc.dispose();
    _supplierOther.dispose();
    _supplierAmount.dispose();
    _jobTotal.dispose();
    _cash.dispose();
    _online.dispose();
    _customerName.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final jobTotalVal = roundMoney(parseMoneyInput(_jobTotal.text));
    if (jobTotalVal <= 0.005) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter total job amount (₹).'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final supplierTotal = roundMoney(parseMoneyInput(_supplierAmount.text));
    if (supplierTotal > jobTotalVal + 0.02) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Supplier amount cannot exceed job amount (${formatMoney(jobTotalVal)}).',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final svcCash = roundMoney(parseMoneyInput(_cash.text));
    final svcOnline = roundMoney(parseMoneyInput(_online.text));
    if (!partSumMatchesTotal(svcCash, svcOnline, jobTotalVal)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash + online must equal ${formatMoney(jobTotalVal)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final opt = DemoSuppliers.byId(_supplierId);
    String supplierName;
    if (_supplierId == 'other') {
      supplierName = _supplierOther.text.trim();
      if (supplierName.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter the supplier or partner name.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    } else {
      supplierName = opt?.name ?? '';
    }

    final sup = supplierTotal;
    final updated = SaleRecord(
      id: widget.sale.id,
      at: widget.sale.at,
      kind: SaleKind.service,
      title: _desc.text.trim(),
      total: jobTotalVal,
      paidCash: svcCash,
      paidOnline: svcOnline,
      paidEmi: 0,
      serviceMode: _mode,
      supplierName: supplierName.isEmpty ? null : supplierName,
      supplierTotal: sup,
      supplierPaidCash: widget.sale.supplierPaidCash,
      supplierPaidOnline: widget.sale.supplierPaidOnline,
      customerName: _customerName.text.trim().isEmpty
          ? null
          : _customerName.text.trim(),
      customerPhone: _digitsOnlyPhone(_customerPhone.text).isEmpty
          ? null
          : _digitsOnlyPhone(_customerPhone.text),
      customerAddress: _customerAddress.text.trim().isEmpty
          ? null
          : _customerAddress.text.trim(),
    );

    await context.read<ShopStore>().updateSale(updated);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  static final _moneyInput = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Edit service sale'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _desc,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Service description',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter details' : null,
                ),
                const SizedBox(height: 12),
                SegmentedButton<ServiceWorkMode>(
                  segments: const [
                    ButtonSegment<ServiceWorkMode>(
                      value: ServiceWorkMode.self,
                      label: Text('Self'),
                      icon: Icon(Icons.handyman_outlined, size: 16),
                    ),
                    ButtonSegment<ServiceWorkMode>(
                      value: ServiceWorkMode.thirdParty,
                      label: Text('Third party'),
                      icon: Icon(Icons.store_mall_directory_outlined, size: 16),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (next) {
                    if (next.isEmpty) return;
                    setState(() => _mode = next.first);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey<String>('edit_supplier_$_supplierId'),
                  initialValue: _supplierId,
                  decoration: const InputDecoration(
                    labelText: 'Supplier / partner',
                  ),
                  items: [
                    for (final o in DemoSuppliers.options)
                      DropdownMenuItem(value: o.id, child: Text(o.name)),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _supplierId = v);
                  },
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Choose supplier' : null,
                ),
                if (_supplierId == 'other') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _supplierOther,
                    decoration: const InputDecoration(
                      labelText: 'Supplier name',
                    ),
                    validator: (v) {
                      if (_supplierId != 'other') return null;
                      if (v == null || v.trim().isEmpty) return 'Enter name';
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _jobTotal,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: _moneyInput,
                  decoration: const InputDecoration(
                    labelText: 'Total job amount (₹)',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _supplierAmount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: _moneyInput,
                  decoration: const InputDecoration(
                    labelText: 'Supplier amount (₹)',
                  ),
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
                const SizedBox(height: 16),
                Text(
                  'Customer',
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _customerName,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: _validateCustomerName,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _customerPhone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                  validator: _validateCustomerPhone,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _customerAddress,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Address (optional)',
                  ),
                ),
              ],
            ),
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
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
