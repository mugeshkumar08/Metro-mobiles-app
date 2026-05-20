import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../catalog/demo_product_catalog.dart';
import '../catalog/product_catalog.dart';
import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/mobile_sale_invoice.dart';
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


/// Returns `true` if the sale was saved.
Future<bool> showEditMobileSaleSheet(
  BuildContext context,
  SaleRecord sale,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => EditMobileSaleSheet(sale: sale),
  );
  return saved == true;
}

class EditMobileSaleSheet extends StatefulWidget {
  const EditMobileSaleSheet({super.key, required this.sale});

  final SaleRecord sale;

  @override
  State<EditMobileSaleSheet> createState() => _EditMobileSaleSheetState();
}

class _EditMobileSaleSheetState extends State<EditMobileSaleSheet> {
  static const double _kGst = 0.18;

  final _catalog = DemoProductCatalog();
  String? _categoryId;
  String? _productId;

  late List<MobileInvoiceLine> _lines;
  late final TextEditingController _draftName;
  late final TextEditingController _draftQty;
  late final TextEditingController _draftPrice;
  late final TextEditingController _discount;
  late final TextEditingController _initial;
  late final TextEditingController _emi;
  late final TextEditingController _cash;
  late final TextEditingController _online;
  late final TextEditingController _customerName;
  late final TextEditingController _customerPhone;
  late final TextEditingController _customerAddress;
  final _formKey = GlobalKey<FormState>();

  double get _subtotal => _lines.fold<double>(
    0,
    (a, b) => a + roundMoney(b.quantity * b.unitPrice),
  );

  double _parsedDiscountRaw() {
    final d = double.tryParse(_discount.text.trim()) ?? 0;
    return d < 0 ? 0.0 : d;
  }

  double get _gstAmount => roundMoney(_subtotal * _kGst);

  double get _totalBeforeDiscount => roundMoney(_subtotal + _gstAmount);

  double get _discountApplied {
    final cap = _totalBeforeDiscount;
    final d = _parsedDiscountRaw();
    return d > cap ? cap : d;
  }

  double get _netAfterDiscount =>
      roundMoney(_totalBeforeDiscount - _discountApplied);


  double get _grandTotal => _netAfterDiscount;

  @override
  void initState() {
    super.initState();
    final s = widget.sale;
    _lines = List<MobileInvoiceLine>.from(mobileInvoiceLinesForSale(s));
    _draftName = TextEditingController();
    _draftQty = TextEditingController(text: '1');
    _draftPrice = TextEditingController();
    _discount = TextEditingController(
      text: s.discountAmount > 0.005
          ? s.discountAmount.toStringAsFixed(2)
          : '',
    );
    final upfront = s.paidCash + s.paidOnline;
    _initial = TextEditingController(
      text: upfront > 0 ? upfront.toStringAsFixed(2) : '',
    );
    _emi = TextEditingController(
      text: s.paidEmi > 0 ? s.paidEmi.toStringAsFixed(2) : '',
    );
    _cash = TextEditingController(text: s.paidCash.toStringAsFixed(2));
    _online = TextEditingController(text: s.paidOnline.toStringAsFixed(2));
    _customerName = TextEditingController(text: s.customerName ?? '');
    _customerPhone = TextEditingController(text: s.customerPhone ?? '');
    _customerAddress = TextEditingController(text: s.customerAddress ?? '');

    _resetCatalogSelection();
    _discount.addListener(_rebudget);
    _initial.addListener(_rebudget);
    _emi.addListener(_rebudget);
    _cash.addListener(_rebudget);
    _online.addListener(_rebudget);
    _draftQty.addListener(_rebudget);
    _draftPrice.addListener(_rebudget);
  }

  void _rebudget() => setState(() {});

  void _resetCatalogSelection() {
    final cats = _catalog.categories;
    if (cats.isEmpty) return;
    _categoryId = cats.first.id;
    final prods = _catalog.productsForCategory(_categoryId!);
    if (prods.isEmpty) return;
    _productId = prods.first.id;
    _applyProduct(prods.first);
  }

  void _applyProduct(CatalogProduct p) {
    _draftName.text = p.name;
    if (p.unitPrice > 0) {
      _draftPrice.text = p.unitPrice.toStringAsFixed(2);
    } else {
      _draftPrice.clear();
    }
  }

  @override
  void dispose() {
    _discount.removeListener(_rebudget);
    _initial.removeListener(_rebudget);
    _emi.removeListener(_rebudget);
    _cash.removeListener(_rebudget);
    _online.removeListener(_rebudget);
    _draftQty.removeListener(_rebudget);
    _draftPrice.removeListener(_rebudget);
    _draftName.dispose();
    _draftQty.dispose();
    _draftPrice.dispose();
    _discount.dispose();
    _initial.dispose();
    _emi.dispose();
    _cash.dispose();
    _online.dispose();
    _customerName.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    super.dispose();
  }

  void _addLine() {
    final name = _draftName.text.trim();
    final qty = int.tryParse(_draftQty.text.trim());
    final price = double.tryParse(_draftPrice.text.trim());
    if (name.isEmpty || qty == null || qty <= 0 || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter name, quantity, and unit price.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      _lines = [
        ..._lines,
        MobileInvoiceLine(productName: name, quantity: qty, unitPrice: price),
      ];
      _draftQty.text = '1';
    });
  }

  void _removeLine(int i) {
    setState(() {
      _lines = List<MobileInvoiceLine>.from(_lines)..removeAt(i);
    });
  }

  void _fillFullCash() {
    final g = _grandTotal;
    if (g <= 0) return;
    setState(() {
      _initial.clear();
      _emi.text = '0';
      _cash.text = g.toStringAsFixed(2);
      _online.text = '0';
    });
  }

  void _fillFullOnline() {
    final g = _grandTotal;
    if (g <= 0) return;
    setState(() {
      _initial.clear();
      _emi.text = '0';
      _cash.text = '0';
      _online.text = g.toStringAsFixed(2);
    });
  }

  void _fillAllEmi() {
    final g = _grandTotal;
    if (g <= 0) return;
    setState(() {
      _initial.text = '0';
      _emi.text = g.toStringAsFixed(2);
      _cash.text = '0';
      _online.text = '0';
    });
  }

  void _fillInitialToCash() {
    final initial = double.tryParse(_initial.text.trim()) ?? 0;
    if (initial <= 0) return;
    setState(() {
      _cash.text = initial.toStringAsFixed(2);
      _online.text = '0';
    });
  }

  void _fillInitialToOnline() {
    final initial = double.tryParse(_initial.text.trim()) ?? 0;
    if (initial <= 0) return;
    setState(() {
      _cash.text = '0';
      _online.text = initial.toStringAsFixed(2);
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one line item.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final grand = _grandTotal;
    var initial = roundMoney(parseMoneyInput(_initial.text));
    var emi = roundMoney(parseMoneyInput(_emi.text));
    final cash = roundMoney(parseMoneyInput(_cash.text));
    final online = roundMoney(parseMoneyInput(_online.text));

    if (!partSumMatchesTotal(initial, emi, grand) &&
        initial <= 0.005 &&
        emi <= 0.005 &&
        partSumMatchesTotal(cash, online, grand)) {
      initial = grand;
      emi = 0;
    }

    if (!partSumMatchesTotal(initial, emi, grand)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Initial + EMI must equal ${formatMoney(grand)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!partSumMatchesTotal(cash, online, initial)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash + online must equal initial ${formatMoney(initial)}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }


    final title = _lines.length == 1
        ? _lines.first.productName.trim()
        : '${_lines.first.productName.trim()} + ${_lines.length - 1} more';

    final updated = SaleRecord(
      id: widget.sale.id,
      at: widget.sale.at,
      kind: widget.sale.kind,
      title: title,
      quantity: _lines.length == 1 ? _lines.first.quantity : null,
      unitPrice: _lines.length == 1 ? _lines.first.unitPrice : null,
      total: grand,
      paidCash: cash,
      paidOnline: online,
      paidEmi: emi,
      customerName: _customerName.text.trim().isEmpty
          ? null
          : _customerName.text.trim(),
      customerPhone: _digitsOnlyPhone(_customerPhone.text).isEmpty
          ? null
          : _digitsOnlyPhone(_customerPhone.text),
      customerAddress: _customerAddress.text.trim().isEmpty
          ? null
          : _customerAddress.text.trim(),
      invoiceLinesJson: MobileInvoiceLine.encodeList(_lines),
      discountAmount: _discountApplied,
      gstRate: _kGst,
      gstAmount: _gstAmount,
    );

    await context.read<ShopStore>().updateSale(updated);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final h = MediaQuery.sizeOf(context).height * 0.92;
    final products = _categoryId == null
        ? <CatalogProduct>[]
        : _catalog.productsForCategory(_categoryId!);

    return Material(
      color: AppTheme.glassFill,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: SafeArea(
        child: SizedBox(
          height: h,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Text(
                      'Edit sale',
                      style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _customerName,
                          decoration: const InputDecoration(
                            labelText: 'Customer name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: _validateCustomerName,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _customerPhone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: _validateCustomerPhone,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _customerAddress,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Address (optional)',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Line items',
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey<String>('edit_cat_$_categoryId'),
                          initialValue: _categoryId,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: [
                            for (final c in _catalog.categories)
                              DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _categoryId = v;
                              final list = _catalog.productsForCategory(v);
                              if (list.isEmpty) {
                                _productId = null;
                              } else {
                                _productId = list.first.id;
                                _applyProduct(list.first);
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey<String>(
                            'edit_prod_${_categoryId}_$_productId',
                          ),
                          initialValue: _productId != null &&
                                  products.any((e) => e.id == _productId)
                              ? _productId
                              : null,
                          decoration: const InputDecoration(
                            labelText: 'Product',
                            prefixIcon: Icon(Icons.phone_android_rounded),
                          ),
                          items: [
                            for (final p in products)
                              DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) {
                            if (v == null) return;
                            final m = products.where((e) => e.id == v);
                            if (m.isEmpty) return;
                            setState(() {
                              _productId = v;
                              _applyProduct(m.first);
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _draftName,
                          decoration: const InputDecoration(
                            labelText: 'Line name',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _draftQty,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  labelText: 'Qty',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _draftPrice,
                                keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Unit price',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _addLine,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add to invoice'),
                        ),
                        if (_lines.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          ...List<Widget>.generate(_lines.length, (i) {
                            final line = _lines[i];
                            final amt =
                                roundMoney(line.quantity * line.unitPrice);
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(line.productName),
                              subtitle: Text(
                                '${line.quantity} × ${formatMoney(line.unitPrice)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatMoney(amt),
                                    style: t.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _removeLine(i),
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          controller: _discount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Discount (₹)',
                            hintText: 'Off total after GST',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Totals: ${formatMoney(_subtotal)} + GST → ${formatMoney(_grandTotal)}',
                          style: t.bodySmall?.copyWith(
                            color: AppTheme.textSecondaryLight,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Payment',
                          style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _initial,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Initial (₹)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _emi,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'EMI (₹)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _cash,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Cash (₹)',
                                ),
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
                                decoration: const InputDecoration(
                                  labelText: 'Online (₹)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed:
                                  _grandTotal > 0 ? _fillFullCash : null,
                              child: const Text('Full pay · cash'),
                            ),
                            OutlinedButton(
                              onPressed:
                                  _grandTotal > 0 ? _fillFullOnline : null,
                              child: const Text('Full pay · online'),
                            ),
                            OutlinedButton(
                              onPressed: _grandTotal > 0 ? _fillAllEmi : null,
                              child: const Text('All EMI'),
                            ),
                            OutlinedButton(
                              onPressed: _fillInitialToCash,
                              child: const Text('Upfront → cash'),
                            ),
                            OutlinedButton(
                              onPressed: _fillInitialToOnline,
                              child: const Text('Upfront → online'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
