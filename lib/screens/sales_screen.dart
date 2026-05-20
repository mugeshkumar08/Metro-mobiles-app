import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../catalog/demo_product_catalog.dart';
import '../catalog/demo_suppliers.dart';
import '../catalog/product_catalog.dart';
import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../widgets/premium_mobile_invoice_sheet.dart';
import '../widgets/premium_service_invoice_sheet.dart';
import '../widgets/premium_surface.dart';

String _guessCategoryIdFromManual(String label) {
  final v = label.toLowerCase();
  if (v.contains('phone') || v.contains('mobile')) return 'phones';
  if (v.contains('access')) return 'accessories';
  return '';
}

String? _validateCustomerName(String? v) {
  if (v == null || v.trim().isEmpty) return 'Enter customer name';
  return null;
}

String? _validateCustomerPhone(String? v) {
  final raw = (v ?? '').trim();
  if (raw.isEmpty) return 'Enter phone number';
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return 'Enter at least 10 digits';
  if (digits.length > 15) return 'Too many digits';
  return null;
}

String _digitsOnlyPhone(String raw) => raw.replaceAll(RegExp(r'\D'), '');


class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);

  final DemoProductCatalog _catalog = DemoProductCatalog();
  String? _mobileCategoryId;
  String? _mobileBrandId;
  String? _mobileProductId;

  String _mobileColor = '';
  final _mobileImei1 = TextEditingController();
  final _mobileImei2 = TextEditingController();
  String _mobilePhoneCondition = 'new';

  final _mobileName = TextEditingController();
  final _mobileQty = TextEditingController(text: '1');
  final _mobilePrice = TextEditingController();
  final _mobileDiscount = TextEditingController();
  List<MobileInvoiceLine> _mobileLines = [];
  String _mobileSourceTab = 'myself';
  final _manualCategory = TextEditingController();
  final _manualBrand = TextEditingController();
  final _manualProduct = TextEditingController();
  final _manualColor = TextEditingController();

  bool _mobilePartialMode = false;
  static const double _kMobileGstRate = 0.18;

  final _mobileCash = TextEditingController();
  final _mobileOnline = TextEditingController();
  final _mobileInitial = TextEditingController();
  final _mobileEmi = TextEditingController();

  String? _accessoryCategoryId;
  String? _accessoryBrandId;
  String? _accessoryProductId;
  String _accessoryColor = '';
  final _accessoryName = TextEditingController();
  final _accessoryQty = TextEditingController(text: '1');
  final _accessoryPrice = TextEditingController();
  final _accessoryDiscount = TextEditingController();
  List<MobileInvoiceLine> _accessoryLines = [];
  String _accessorySourceTab = 'myself';
  final _manualAccCategory = TextEditingController();
  final _manualAccBrand = TextEditingController();
  final _manualAccProduct = TextEditingController();
  final _manualAccColor = TextEditingController();
  bool _accessoryPartialMode = false;
  final _accessoryCash = TextEditingController();
  final _accessoryOnline = TextEditingController();

  final _serviceDesc = TextEditingController();
  ServiceWorkMode _serviceMode = ServiceWorkMode.self;
  String _serviceSupplierId = DemoSuppliers.options.first.id;
  final _supplierOtherName = TextEditingController();
  final _supplierAmount = TextEditingController();
  final _serviceJobTotal = TextEditingController();
  final _serviceCash = TextEditingController();
  final _serviceOnline = TextEditingController();
  bool _servicePartialMode = false;

  final _customerName = TextEditingController();
  final _customerPhone = TextEditingController();
  final _customerAddress = TextEditingController();

  String? _currentDraftId;


  final _formMobile = GlobalKey<FormState>();
  final _formAccessory = GlobalKey<FormState>();
  final _formService = GlobalKey<FormState>();

  double get _mobileSubtotal => _mobileLines.fold<double>(
        0,
        (a, b) => a + roundMoney(b.quantity * b.unitPrice),
      );

  double _mobileParsedDiscountRaw() {
    final d = double.tryParse(_mobileDiscount.text.trim()) ?? 0;
    return d < 0 ? 0.0 : d;
  }

  double get _mobileGstAmount => roundMoney(_mobileSubtotal * _kMobileGstRate);

  double get _mobileTotalBeforeDiscount =>
      roundMoney(_mobileSubtotal + _mobileGstAmount);

  double get _mobileDiscountApplied {
    final cap = _mobileTotalBeforeDiscount;
    final d = _mobileParsedDiscountRaw();
    return d > cap ? cap : d;
  }

  double get _mobileNetAfterDiscount =>
      roundMoney(_mobileTotalBeforeDiscount - _mobileDiscountApplied);

  double get _mobileGrandTotal => _mobileNetAfterDiscount;

  double get _supplierBillTotal =>
      double.tryParse(_supplierAmount.text.trim()) ?? 0;

  double get _jobTotalAmount =>
      double.tryParse(_serviceJobTotal.text.trim()) ?? 0;

  double get _accessorySubtotal => _accessoryLines.fold<double>(
        0,
        (a, b) => a + roundMoney(b.quantity * b.unitPrice),
      );

  double _accessoryParsedDiscountRaw() {
    final d = double.tryParse(_accessoryDiscount.text.trim()) ?? 0;
    return d < 0 ? 0.0 : d;
  }

  double get _accessoryGstAmount =>
      roundMoney(_accessorySubtotal * _kMobileGstRate);

  double get _accessoryTotalBeforeDiscount =>
      roundMoney(_accessorySubtotal + _accessoryGstAmount);

  double get _accessoryDiscountApplied {
    final cap = _accessoryTotalBeforeDiscount;
    final d = _accessoryParsedDiscountRaw();
    return d > cap ? cap : d;
  }

  double get _accessoryGrandTotal =>
      roundMoney(_accessoryTotalBeforeDiscount - _accessoryDiscountApplied);

  bool get _canPreviewServiceInvoice {
    final desc = _serviceDesc.text.trim();
    final job = roundMoney(parseMoneyInput(_serviceJobTotal.text));
    if (desc.isEmpty || job <= 0.005) return false;
    if (_servicePartialMode) return true;
    final cash = roundMoney(parseMoneyInput(_serviceCash.text));
    final online = roundMoney(parseMoneyInput(_serviceOnline.text));
    return partSumMatchesTotal(cash, online, job);
  }

  Future<void> _previewServiceInvoice() async {
    if (!(_formService.currentState?.validate() ?? false)) return;
    final desc = _serviceDesc.text.trim();
    final job = roundMoney(parseMoneyInput(_serviceJobTotal.text));
    if (job <= 0.005) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter total job amount (₹).'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final cash = roundMoney(parseMoneyInput(_serviceCash.text));
    final online = roundMoney(parseMoneyInput(_serviceOnline.text));
    if (!_servicePartialMode && !partSumMatchesTotal(cash, online, job)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash + online must equal ${formatMoney(job)} (or turn on Partial Payment)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!context.mounted) return;
    await showServiceInvoiceSheet(
      context,
      data: ServiceInvoiceViewData(
        description: desc,
        totalAmount: job,
        paidCash: cash,
        paidOnline: online,
        customerName: _customerName.text.trim().isEmpty
            ? null
            : _customerName.text.trim(),
        customerPhone: _customerPhone.text.trim().isEmpty
            ? null
            : _digitsOnlyPhone(_customerPhone.text),
        customerAddress: _customerAddress.text.trim().isEmpty
            ? null
            : _customerAddress.text.trim(),
      ),
    );
  }

  void _rebudgetFields() => setState(() {});
  void _onServiceJobOrSupplierChanged() => _rebudgetFields();

  void _applyMobileProduct(CatalogProduct p) {
    _mobileName.text = p.name;
    if (p.unitPrice > 0) {
      _mobilePrice.text = p.unitPrice.toStringAsFixed(2);
    } else {
      _mobilePrice.clear();
    }
    if (p.colors.isNotEmpty) {
      _mobileColor = p.colors.first;
    } else {
      _mobileColor = '';
    }
    _mobilePhoneCondition =
        p.phoneCondition == 'second_hand' ? 'second_hand' : 'new';
    _mobileImei1.clear();
    _mobileImei2.clear();
  }

  void _resetMobileCatalogSelection() {
    final cats = _catalog.categories;
    if (cats.isEmpty) return;
    _mobileCategoryId = cats.first.id;
    final brands = _catalog.brandsForCategory(_mobileCategoryId!);
    _mobileBrandId = brands.isNotEmpty ? brands.first.id : null;
    final prods = _catalog.productsForCategory(
      _mobileCategoryId!,
      brandId: _mobileBrandId,
    );
    if (prods.isEmpty) return;
    _mobileProductId = prods.first.id;
    _applyMobileProduct(prods.first);
  }

  @override
  void initState() {
    super.initState();
    _resetMobileCatalogSelection();
    _mobileQty.addListener(_rebudgetFields);
    _mobilePrice.addListener(_rebudgetFields);
    _mobileDiscount.addListener(_rebudgetFields);
    _mobileInitial.addListener(_rebudgetFields);
    _mobileCash.addListener(_rebudgetFields);
    _mobileOnline.addListener(_rebudgetFields);
    _serviceJobTotal.addListener(_onServiceJobOrSupplierChanged);
    _supplierAmount.addListener(_onServiceJobOrSupplierChanged);
    _serviceDesc.addListener(_rebudgetFields);
    _serviceCash.addListener(_rebudgetFields);
    _serviceOnline.addListener(_rebudgetFields);
    _supplierOtherName.addListener(_rebudgetFields);
  }

  @override
  void dispose() {
    _mobileQty.removeListener(_rebudgetFields);
    _mobilePrice.removeListener(_rebudgetFields);
    _mobileDiscount.removeListener(_rebudgetFields);
    _mobileInitial.removeListener(_rebudgetFields);
    _mobileCash.removeListener(_rebudgetFields);
    _mobileOnline.removeListener(_rebudgetFields);
    _serviceJobTotal.removeListener(_onServiceJobOrSupplierChanged);
    _supplierAmount.removeListener(_onServiceJobOrSupplierChanged);
    _serviceDesc.removeListener(_rebudgetFields);
    _serviceCash.removeListener(_rebudgetFields);
    _serviceOnline.removeListener(_rebudgetFields);
    _supplierOtherName.removeListener(_rebudgetFields);
    _tabs.dispose();
    _mobileName.dispose();
    _mobileQty.dispose();
    _mobilePrice.dispose();
    _mobileDiscount.dispose();
    _mobileInitial.dispose();
    _mobileCash.dispose();
    _mobileOnline.dispose();
    _mobileEmi.dispose();
    _mobileImei1.dispose();
    _mobileImei2.dispose();
    _serviceDesc.dispose();
    _supplierOtherName.dispose();
    _supplierAmount.dispose();
    _serviceJobTotal.dispose();
    _serviceCash.dispose();
    _serviceOnline.dispose();
    _customerName.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    _manualCategory.dispose();
    _manualBrand.dispose();
    _manualProduct.dispose();
    _manualColor.dispose();
    super.dispose();
  }

  void _resetForm() {
    setState(() {
      _currentDraftId = null;
      _customerName.clear();
      _customerPhone.clear();
      _customerAddress.clear();

      _mobileLines = [];
      _mobileDiscount.clear();
      _mobileQty.text = '1';
      _mobileCash.clear();
      _mobileOnline.clear();
      _mobileInitial.clear();
      _mobileEmi.clear();
      _mobilePartialMode = false;
      _resetMobileCatalogSelection();

      _serviceDesc.clear();
      _supplierOtherName.clear();
      _supplierAmount.clear();
      _serviceJobTotal.clear();
      _serviceCash.clear();
      _serviceOnline.clear();
      _serviceMode = ServiceWorkMode.self;
      _serviceSupplierId = DemoSuppliers.options.first.id;
      _servicePartialMode = false;
    });
  }

  void _addMobileLineToInvoice() {
    final isNearShop = _mobileSourceTab == 'near_shop';
    final name =
        isNearShop ? _manualProduct.text.trim() : _mobileName.text.trim();
    final qty = int.tryParse(_mobileQty.text.trim());
    final price = double.tryParse(_mobilePrice.text.trim());

    if (name.isEmpty || qty == null || qty <= 0 || price == null || price <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter product name, quantity (1+), and unit price to add a line.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final String categoryIdToUse = isNearShop
        ? _guessCategoryIdFromManual(_manualCategory.text)
        : (_mobileCategoryId ?? '');
    final isPhoneCategory =
        categoryIdToUse == 'phones' || categoryIdToUse == 'feature';

    setState(() {
      _mobileLines = [
        ..._mobileLines,
        MobileInvoiceLine(
          productName: name,
          quantity: qty,
          unitPrice: price,
          brandName: isNearShop
              ? (_manualBrand.text.trim().isNotEmpty
                  ? _manualBrand.text.trim()
                  : null)
              : (_mobileBrandId != null
                  ? _catalog.brands
                      .where((b) => b.id == _mobileBrandId)
                      .map((b) => b.name)
                      .firstOrNull
                  : null),
          color: isNearShop
              ? (_manualColor.text.trim().isNotEmpty
                  ? _manualColor.text.trim()
                  : null)
              : (_mobileColor.isNotEmpty ? _mobileColor : null),
          imei1: _mobileImei1.text.trim().isNotEmpty
              ? _mobileImei1.text.trim()
              : null,
          imei2: _mobileImei2.text.trim().isNotEmpty
              ? _mobileImei2.text.trim()
              : null,
          phoneCondition: isPhoneCategory ? _mobilePhoneCondition : null,
        ),
      ];
      _mobileQty.text = '1';
      _mobileImei1.clear();
      _mobileImei2.clear();
      if (isNearShop) {
        _manualProduct.clear();
        _manualBrand.clear();
        _manualCategory.clear();
        _manualColor.clear();
        _mobilePrice.clear();
      }
    });
  }

  void _removeMobileLineAt(int index) {
    setState(() {
      _mobileLines = List<MobileInvoiceLine>.from(_mobileLines)
        ..removeAt(index);
    });
  }

  void _addAccessoryLine() {
    final nameVal = _accessoryName.text.trim();
    final qtyVal = int.tryParse(_accessoryQty.text.trim()) ?? 0;
    final priceVal = double.tryParse(_accessoryPrice.text.trim()) ?? 0;

    if (nameVal.isEmpty || qtyVal <= 0 || priceVal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid name, quantity, and price.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _accessoryLines.add(
        MobileInvoiceLine(
          productName: nameVal,
          quantity: qtyVal,
          unitPrice: priceVal,
          brandName: _accessoryBrandId != null
              ? _catalog.brands
                  .where((b) => b.id == _accessoryBrandId)
                  .firstOrNull
                  ?.name
              : _manualAccBrand.text.trim().isNotEmpty
                  ? _manualAccBrand.text.trim()
                  : null,
          color: _accessoryColor.isNotEmpty
              ? _accessoryColor
              : _manualAccColor.text.trim().isNotEmpty
                  ? _manualAccColor.text.trim()
                  : null,
        ),
      );

      _accessoryName.clear();
      _accessoryQty.text = '1';
      _accessoryPrice.clear();
      _accessoryColor = '';
      _manualAccProduct.clear();
      _manualAccColor.clear();
    });
  }

  void _removeAccessoryLineAt(int index) {
    setState(() {
      _accessoryLines = List<MobileInvoiceLine>.from(_accessoryLines)
        ..removeAt(index);
    });
  }

  void _resetAccessoryCatalogSelection() {
    setState(() {
      _accessoryCategoryId = null;
      _accessoryBrandId = null;
      _accessoryProductId = null;
      _accessoryName.clear();
      _accessoryPrice.clear();
      _accessoryColor = '';
      _manualAccCategory.clear();
      _manualAccBrand.clear();
      _manualAccProduct.clear();
      _manualAccColor.clear();
    });
  }

  void _applyAccessoryProduct(CatalogProduct p) {
    _accessoryName.text = p.name;
    _accessoryPrice.text = p.unitPrice.toStringAsFixed(0);
    _accessoryColor = p.colors.isNotEmpty ? p.colors.first : '';
  }

  Future<void> _previewMobileInvoice() async {
    if (_mobileLines.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one line to preview the invoice.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final cash = double.tryParse(_mobileCash.text.trim()) ?? 0;
    final online = double.tryParse(_mobileOnline.text.trim()) ?? 0;
    final emi = double.tryParse(_mobileEmi.text.trim()) ?? 0;
    final pending = _mobileGrandTotal - (cash + online + emi);

    if (!context.mounted) return;
    await showPremiumMobileInvoiceSheet(
      context,
      lines: List<MobileInvoiceLine>.from(_mobileLines),
      subtotal: _mobileSubtotal,
      discount: _mobileDiscountApplied,
      gstRate: _kMobileGstRate,
      gstAmount: _mobileGstAmount,
      grandTotal: _mobileGrandTotal,
      paidCash: cash,
      paidOnline: online,
      paidEmi: emi,
      pendingAmount: pending > 0.005 ? pending : 0,
      customerName: _customerName.text.trim().isEmpty
          ? null
          : _customerName.text.trim(),
      customerPhone: _customerPhone.text.trim().isEmpty
          ? null
          : _digitsOnlyPhone(_customerPhone.text),
    );
  }

  Future<void> _saveMobile() async {
    if (!(_formMobile.currentState?.validate() ?? false)) return;
    if (_mobileLines.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one product line to the invoice.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final grand = _mobileGrandTotal;
    var initial = roundMoney(parseMoneyInput(_mobileInitial.text));
    var emi = roundMoney(parseMoneyInput(_mobileEmi.text));
    final cash = roundMoney(parseMoneyInput(_mobileCash.text));
    final online = roundMoney(parseMoneyInput(_mobileOnline.text));

    if (_mobilePartialMode) {
    } else {
      if (!partSumMatchesTotal(initial, emi, grand) &&
          initial <= 0.005 &&
          emi <= 0.005 &&
          partSumMatchesTotal(cash, online, grand)) {
        initial = grand;
        emi = 0;
      }
      if (!partSumMatchesTotal(initial, emi, grand)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Initial + EMI must equal bill total ${formatMoney(grand)}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (!partSumMatchesTotal(cash, online, initial)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Cash + online must equal initial (upfront) ${formatMoney(initial)}',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    await context.read<ShopStore>().addMobileSale(
          lines: List<MobileInvoiceLine>.from(_mobileLines),
          discountAmount: _mobileDiscountApplied,
          gstRate: _kMobileGstRate,
          gstAmount: _mobileGstAmount,
          grandTotal: grand,
          paidCash: cash,
          paidOnline: online,
          paidEmi: emi,
          customerName: _customerName.text.trim(),
          customerPhone: _digitsOnlyPhone(_customerPhone.text),
          customerAddress: _customerAddress.text.trim().isEmpty
              ? null
              : _customerAddress.text.trim(),
          partialPayment: _mobilePartialMode,
        );

    if (_currentDraftId != null) {
      await context.read<ShopStore>().deleteDraft(_currentDraftId!);
      _currentDraftId = null;
    }

    if (!mounted) return;
    final pendingAmt = _mobilePartialMode
        ? roundMoney(grand - cash - online - emi)
        : 0.0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pendingAmt > 0.005
              ? 'Sale saved · ${formatMoney(grand)} · Pending ${formatMoney(pendingAmt)}'
              : 'Saved sale · ${formatMoney(grand)}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _mobileLines = [];
    _mobileDiscount.clear();
    _mobileQty.text = '1';
    _mobileCash.clear();
    _mobileOnline.clear();
    _mobileInitial.clear();
    _mobileEmi.clear();
    _customerName.clear();
    _customerPhone.clear();
    _customerAddress.clear();
    setState(() {
      _mobilePartialMode = false;
      _mobileColor = '';
      _mobilePhoneCondition = 'new';
      _resetMobileCatalogSelection();
    });
  }

  Future<void> _saveAccessory() async {
    if (!(_formAccessory.currentState?.validate() ?? false)) return;
    if (_accessoryLines.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one accessory line to the invoice.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final grand = _accessoryGrandTotal;
    final cash = roundMoney(parseMoneyInput(_accessoryCash.text));
    final online = roundMoney(parseMoneyInput(_accessoryOnline.text));

    if (!_accessoryPartialMode &&
        !partSumMatchesTotal(cash, online, grand)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash + online must equal grand total ${formatMoney(grand)} (or turn on Partial Payment)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    await context.read<ShopStore>().addAccessorySale(
          lines: List<MobileInvoiceLine>.from(_accessoryLines),
          discountAmount: _accessoryDiscountApplied,
          gstRate: _kMobileGstRate,
          gstAmount: _accessoryGstAmount,
          grandTotal: grand,
          paidCash: cash,
          paidOnline: online,
          customerName: _customerName.text.trim(),
          customerPhone: _customerPhone.text.trim(),
          customerAddress: _customerAddress.text.trim(),
          partialPayment: _accessoryPartialMode,
        );

    if (_currentDraftId != null) {
      await context.read<ShopStore>().deleteDraft(_currentDraftId!);
      _currentDraftId = null;
    }

    if (!mounted) return;
    final pendingAmt = _accessoryPartialMode
        ? roundMoney(grand - cash - online)
        : 0.0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          pendingAmt > 0.005
              ? 'Accessory sale saved · ${formatMoney(grand)} · Pending ${formatMoney(pendingAmt)}'
              : 'Saved accessory sale · ${formatMoney(grand)}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _accessoryLines = [];
    _accessoryDiscount.clear();
    _accessoryQty.text = '1';
    _accessoryCash.clear();
    _accessoryOnline.clear();
    _customerName.clear();
    _customerPhone.clear();
    _customerAddress.clear();
    setState(() {
      _accessoryPartialMode = false;
      _accessoryColor = '';
      _resetAccessoryCatalogSelection();
    });
  }

  Future<void> _saveService() async {
    if (!(_formService.currentState?.validate() ?? false)) return;
    final jobTotalVal = roundMoney(parseMoneyInput(_serviceJobTotal.text));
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
            'Supplier amount cannot exceed total job amount (${formatMoney(jobTotalVal)}).',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final svcCash = roundMoney(parseMoneyInput(_serviceCash.text));
    final svcOnline = roundMoney(parseMoneyInput(_serviceOnline.text));

    if (!_servicePartialMode &&
        !partSumMatchesTotal(svcCash, svcOnline, jobTotalVal)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash + online must equal total job amount ${formatMoney(jobTotalVal)} (or turn on Partial Payment)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final opt = DemoSuppliers.byId(_serviceSupplierId);
    String supplierName;
    if (_serviceSupplierId == 'other') {
      supplierName = _supplierOtherName.text.trim();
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

    await context.read<ShopStore>().addServiceSale(
          description: _serviceDesc.text,
          workMode: _serviceMode,
          supplierName: supplierName,
          jobTotal: jobTotalVal,
          supplierTotal: supplierTotal,
          servicePaidCash: svcCash,
          servicePaidOnline: svcOnline,
          customerName: _customerName.text.trim(),
          customerPhone: _digitsOnlyPhone(_customerPhone.text),
          customerAddress: _customerAddress.text.trim().isEmpty
              ? null
              : _customerAddress.text.trim(),
          partialPayment: _servicePartialMode,
        );

    if (_currentDraftId != null) {
      await context.read<ShopStore>().deleteDraft(_currentDraftId!);
      _currentDraftId = null;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved service · job ${formatMoney(jobTotalVal)}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    _serviceDesc.clear();
    _supplierOtherName.clear();
    _supplierAmount.clear();
    _serviceJobTotal.clear();
    _serviceCash.clear();
    _serviceOnline.clear();
    _customerName.clear();
    _customerPhone.clear();
    _customerAddress.clear();
    setState(() {
      _serviceMode = ServiceWorkMode.self;
      _serviceSupplierId = DemoSuppliers.options.first.id;
      _servicePartialMode = false;
      _currentDraftId = null;
    });
  }

  Future<void> _saveAsDraft() async {
    final store = context.read<ShopStore>();
    final isService = _tabs.index == 2;
    final isAccessory = _tabs.index == 1;
    final type = isService ? 'service' : (isAccessory ? 'accessory' : 'sales');

    String? targetId = _currentDraftId;
    if (_currentDraftId != null) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Draft Options'),
          content: const Text(
              'Do you want to update the current draft or save this as a new draft?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'new'),
              child: const Text('Save as New'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'update'),
              child: const Text('Update Current'),
            ),
          ],
        ),
      );
      if (choice == null) return;
      if (!mounted) return;
      if (choice == 'new') targetId = null;
    }

    String title = _customerName.text.trim();
    if (title.isEmpty) {
      if (isService) {
        title = _serviceDesc.text.trim();
      } else if (isAccessory) {
        title = _accessoryLines.isNotEmpty ? _accessoryLines.first.productName : '';
      } else {
        title = _mobileLines.isNotEmpty ? _mobileLines.first.productName : '';
      }
    }
    if (title.isEmpty) title = 'Bill Draft';

    final Map<String, dynamic> data = {
      'customerName': _customerName.text,
      'customerPhone': _customerPhone.text,
      'customerAddress': _customerAddress.text,
    };

    if (isService) {
      data.addAll({
        'desc': _serviceDesc.text,
        'mode': _serviceMode.name,
        'supplierId': _serviceSupplierId,
        'supplierOther': _supplierOtherName.text,
        'supplierAmt': _supplierAmount.text,
        'jobTotal': _serviceJobTotal.text,
        'cash': _serviceCash.text,
        'online': _serviceOnline.text,
        'partial': _servicePartialMode,
      });
    } else if (isAccessory) {
      data.addAll({
        'lines': MobileInvoiceLine.encodeList(_accessoryLines),
        'discount': _accessoryDiscount.text,
        'cash': _accessoryCash.text,
        'online': _accessoryOnline.text,
        'partial': _accessoryPartialMode,
      });
    } else {
      data.addAll({
        'lines': MobileInvoiceLine.encodeList(_mobileLines),
        'discount': _mobileDiscount.text,
        'initial': _mobileInitial.text,
        'emi': _mobileEmi.text,
        'cash': _mobileCash.text,
        'online': _mobileOnline.text,
        'partial': _mobilePartialMode,
      });
    }

    await store.saveDraft(
      id: targetId,
      type: type,
      title: title,
      dataJson: jsonEncode(data),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Draft saved successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _loadDraft(BillDraft draft) {
    final Map<String, dynamic> data = jsonDecode(draft.dataJson);
    setState(() {
      _currentDraftId = draft.id;
      _customerName.text = data['customerName'] ?? '';
      _customerPhone.text = data['customerPhone'] ?? '';
      _customerAddress.text = data['customerAddress'] ?? '';

      if (draft.type == 'service') {
        _tabs.animateTo(2);
        _serviceDesc.text = data['desc'] ?? '';
        _serviceMode = ServiceWorkMode.values.firstWhere(
          (e) => e.name == data['mode'],
          orElse: () => ServiceWorkMode.self,
        );
        _serviceSupplierId =
            data['supplierId'] ?? DemoSuppliers.options.first.id;
        _supplierOtherName.text = data['supplierOther'] ?? '';
        _supplierAmount.text = data['supplierAmt'] ?? '';
        _serviceJobTotal.text = data['jobTotal'] ?? '';
        _serviceCash.text = data['cash'] ?? '';
        _serviceOnline.text = data['online'] ?? '';
        _servicePartialMode = data['partial'] ?? false;
      } else if (draft.type == 'accessory') {
        _tabs.animateTo(1);
        _accessoryLines = MobileInvoiceLine.decodeList(data['lines']);
        _accessoryDiscount.text = data['discount'] ?? '';
        _accessoryCash.text = data['cash'] ?? '';
        _accessoryOnline.text = data['online'] ?? '';
        _accessoryPartialMode = data['partial'] ?? false;
      } else {
        _tabs.animateTo(0);
        _mobileLines = MobileInvoiceLine.decodeList(data['lines']);
        _mobileDiscount.text = data['discount'] ?? '';
        _mobileInitial.text = data['initial'] ?? '';
        _mobileEmi.text = data['emi'] ?? '';
        _mobileCash.text = data['cash'] ?? '';
        _mobileOnline.text = data['online'] ?? '';
        _mobilePartialMode = data['partial'] ?? false;
      }
    });
  }

  void _showDraftsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DraftsSheet(
        onSelect: (draft) {
          Navigator.pop(context);
          _loadDraft(draft);
        },
      ),
    );
  }

  String _moneyFieldText(double rupees) =>
      (rupeesToPaise(rupees) / 100).toStringAsFixed(2);

  void _fillMobileFullPayCash() {
    final g = _mobileGrandTotal;
    if (g <= 0) return;
    final s = _moneyFieldText(g);
    setState(() {
      _mobileInitial.clear();
      _mobileEmi.text = '0';
      _mobileCash.text = s;
      _mobileOnline.text = '0';
    });
  }

  void _fillMobileFullPayOnline() {
    final g = _mobileGrandTotal;
    if (g <= 0) return;
    final s = _moneyFieldText(g);
    setState(() {
      _mobileInitial.clear();
      _mobileEmi.text = '0';
      _mobileCash.text = '0';
      _mobileOnline.text = s;
    });
  }

  void _fillMobileAllEmi() {
    final g = _mobileGrandTotal;
    if (g <= 0) return;
    final s = _moneyFieldText(g);
    setState(() {
      _mobileInitial.text = '0';
      _mobileEmi.text = s;
      _mobileCash.text = '0';
      _mobileOnline.text = '0';
    });
  }

  void _fillMobileInitialToCash() {
    final initial = roundMoney(parseMoneyInput(_mobileInitial.text));
    if (initial <= 0) return;
    final s = _moneyFieldText(initial);
    setState(() {
      _mobileCash.text = s;
      _mobileOnline.text = '0';
    });
  }

  void _fillMobileInitialToOnline() {
    final initial = roundMoney(parseMoneyInput(_mobileInitial.text));
    if (initial <= 0) return;
    final s = _moneyFieldText(initial);
    setState(() {
      _mobileCash.text = '0';
      _mobileOnline.text = s;
    });
  }

  void _fillServiceAllCash() {
    setState(() {
      final j = _jobTotalAmount;
      if (j <= 0) return;
      _serviceCash.text = j.toStringAsFixed(2);
      _serviceOnline.text = '0';
    });
  }

  void _fillServiceAllOnline() {
    setState(() {
      final j = _jobTotalAmount;
      if (j <= 0) return;
      _serviceCash.text = '0';
      _serviceOnline.text = j.toStringAsFixed(2);
    });
  }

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
                  _SalesPageHeader(
                    t: t,
                    onViewDrafts: _showDraftsSheet,
                    onNewBill: _resetForm,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: PremiumSurface(
                      padding: const EdgeInsets.all(20),
                      radius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _PremiumSalesTabs(controller: _tabs),
                          const SizedBox(height: 18),
                          Expanded(
                            child: TabBarView(
                              controller: _tabs,
                              physics: const BouncingScrollPhysics(),
                              children: [
                                  _MobileForm(
                                    formKey: _formMobile,
                                    sourceTab: _mobileSourceTab,
                                    onSourceTabChanged: (v) =>
                                        setState(() => _mobileSourceTab = v),
                                    manualCategory: _manualCategory,
                                    manualBrand: _manualBrand,
                                    manualProduct: _manualProduct,
                                    manualColor: _manualColor,
                                    onManualCategoryChanged: (_) =>
                                        setState(() {}),
                                    catalog: _catalog,
                                    categoryId: _mobileCategoryId ?? '',
                                    brandId: _mobileBrandId ?? '',
                                    productId: _mobileProductId ?? '',
                                    color: _mobileColor,
                                    imei1: _mobileImei1,
                                    imei2: _mobileImei2,
                                    phoneCondition: _mobilePhoneCondition,
                                    partialMode: _mobilePartialMode,
                                    paidSoFar: roundMoney(
                                      parseMoneyInput(_mobileCash.text) +
                                          parseMoneyInput(_mobileOnline.text),
                                    ),
                                    onCategoryChanged: (id) {
                                      setState(() {
                                        _mobileCategoryId = id;
                                        final brands =
                                            _catalog.brandsForCategory(id);
                                        _mobileBrandId = brands.isNotEmpty
                                            ? brands.first.id
                                            : null;
                                        final list =
                                            _catalog.productsForCategory(
                                          id,
                                          brandId: _mobileBrandId,
                                        );
                                        if (list.isEmpty) {
                                          _mobileProductId = null;
                                          _mobileName.clear();
                                          _mobilePrice.clear();
                                          _mobileColor = '';
                                        } else {
                                          _mobileProductId = list.first.id;
                                          _applyMobileProduct(list.first);
                                        }
                                      });
                                    },
                                    onBrandChanged: (id) {
                                      setState(() {
                                        _mobileBrandId = id;
                                        final list =
                                            _catalog.productsForCategory(
                                          _mobileCategoryId ?? '',
                                          brandId: id,
                                        );
                                        if (list.isEmpty) {
                                          _mobileProductId = null;
                                          _mobileName.clear();
                                          _mobilePrice.clear();
                                          _mobileColor = '';
                                        } else {
                                          _mobileProductId = list.first.id;
                                          _applyMobileProduct(list.first);
                                        }
                                      });
                                    },
                                    onProductChanged: (p) {
                                      setState(() {
                                        _mobileProductId = p.id;
                                        _applyMobileProduct(p);
                                      });
                                    },
                                    onColorChanged: (c) =>
                                        setState(() => _mobileColor = c),
                                    onPhoneConditionChanged: (c) => setState(
                                        () => _mobilePhoneCondition = c),
                                    onPartialModeChanged: (v) =>
                                        setState(() => _mobilePartialMode = v),
                                    invoiceLines: _mobileLines,
                                    onRemoveLine: _removeMobileLineAt,
                                    onAddLine: _addMobileLineToInvoice,
                                    name: _mobileName,
                                    qty: _mobileQty,
                                    price: _mobilePrice,
                                    discount: _mobileDiscount,
                                    subtotal: _mobileSubtotal,
                                    discountApplied: _mobileDiscountApplied,
                                    totalBeforeDiscount:
                                        _mobileTotalBeforeDiscount,
                                    gstRate: _kMobileGstRate,
                                    gstAmount: _mobileGstAmount,
                                    grandTotal: _mobileGrandTotal,
                                    onViewInvoice: _previewMobileInvoice,
                                    initial: _mobileInitial,
                                    cash: _mobileCash,
                                    online: _mobileOnline,
                                    emi: _mobileEmi,
                                    customerName: _customerName,
                                    customerPhone: _customerPhone,
                                    customerAddress: _customerAddress,
                                    onFullPayCash: _mobileGrandTotal > 0
                                        ? _fillMobileFullPayCash
                                        : null,
                                    onFullPayOnline: _mobileGrandTotal > 0
                                        ? _fillMobileFullPayOnline
                                        : null,
                                    onAllEmi: _mobileGrandTotal > 0
                                        ? _fillMobileAllEmi
                                        : null,
                                    onInitialToCash: _fillMobileInitialToCash,
                                    onInitialToOnline:
                                        _fillMobileInitialToOnline,
                                    onSave: _saveMobile,
                                    onSaveDraft: _saveAsDraft,
                                  ),
                                  _MobileForm(
                                    formKey: _formAccessory,
                                    sourceTab: _accessorySourceTab,
                                    onSourceTabChanged: (v) =>
                                        setState(() => _accessorySourceTab = v),
                                    manualCategory: _manualAccCategory,
                                    manualBrand: _manualAccBrand,
                                    manualProduct: _manualAccProduct,
                                    manualColor: _manualAccColor,
                                    onManualCategoryChanged: (_) =>
                                        setState(() {}),
                                    catalog: _catalog,
                                    categoryId: _accessoryCategoryId ?? '',
                                    brandId: _accessoryBrandId ?? '',
                                    productId: _accessoryProductId ?? '',
                                    color: _accessoryColor,
                                    imei1: TextEditingController(),
                                    imei2: TextEditingController(),
                                    phoneCondition: 'new',
                                    partialMode: _accessoryPartialMode,
                                    paidSoFar: roundMoney(
                                      parseMoneyInput(_accessoryCash.text) +
                                          parseMoneyInput(
                                              _accessoryOnline.text),
                                    ),
                                    onCategoryChanged: (id) {
                                      setState(() {
                                        _accessoryCategoryId = id;
                                        final brands =
                                            _catalog.brandsForCategory(id);
                                        _accessoryBrandId = brands.isNotEmpty
                                            ? brands.first.id
                                            : null;
                                        final list =
                                            _catalog.productsForCategory(
                                          id,
                                          brandId: _accessoryBrandId,
                                        );
                                        if (list.isEmpty) {
                                          _accessoryProductId = null;
                                          _accessoryName.clear();
                                          _accessoryPrice.clear();
                                          _accessoryColor = '';
                                        } else {
                                          _accessoryProductId = list.first.id;
                                          _applyAccessoryProduct(list.first);
                                        }
                                      });
                                    },
                                    onBrandChanged: (id) {
                                      setState(() {
                                        _accessoryBrandId = id;
                                        final list =
                                            _catalog.productsForCategory(
                                          _accessoryCategoryId ?? '',
                                          brandId: id,
                                        );
                                        if (list.isEmpty) {
                                          _accessoryProductId = null;
                                          _accessoryName.clear();
                                          _accessoryPrice.clear();
                                          _accessoryColor = '';
                                        } else {
                                          _accessoryProductId = list.first.id;
                                          _applyAccessoryProduct(list.first);
                                        }
                                      });
                                    },
                                    onProductChanged: (p) => setState(() {
                                      _accessoryProductId = p.id;
                                      _applyAccessoryProduct(p);
                                    }),
                                    onColorChanged: (c) =>
                                        setState(() => _accessoryColor = c),
                                    onPhoneConditionChanged: (_) {},
                                    onPartialModeChanged: (v) => setState(
                                        () => _accessoryPartialMode = v),
                                    invoiceLines: _accessoryLines,
                                    onRemoveLine: _removeAccessoryLineAt,
                                    onAddLine: _addAccessoryLine,
                                    name: _accessoryName,
                                    qty: _accessoryQty,
                                    price: _accessoryPrice,
                                    discount: _accessoryDiscount,
                                    subtotal: _accessorySubtotal,
                                    discountApplied: _accessoryDiscountApplied,
                                    totalBeforeDiscount:
                                        _accessoryTotalBeforeDiscount,
                                    gstRate: _kMobileGstRate,
                                    gstAmount: _accessoryGstAmount,
                                    grandTotal: _accessoryGrandTotal,
                                    onViewInvoice: _previewMobileInvoice,
                                    initial: TextEditingController(),
                                    cash: _accessoryCash,
                                    online: _accessoryOnline,
                                    emi: TextEditingController(),
                                    customerName: _customerName,
                                    customerPhone: _customerPhone,
                                    customerAddress: _customerAddress,
                                    onFullPayCash: _accessoryGrandTotal > 0
                                        ? () {
                                            setState(() {
                                              _accessoryCash.text =
                                                  _accessoryGrandTotal
                                                      .toStringAsFixed(2);
                                              _accessoryOnline.text = '0';
                                            });
                                          }
                                        : null,
                                    onFullPayOnline: _accessoryGrandTotal > 0
                                        ? () {
                                            setState(() {
                                              _accessoryCash.text = '0';
                                              _accessoryOnline.text =
                                                  _accessoryGrandTotal
                                                      .toStringAsFixed(2);
                                            });
                                          }
                                        : null,
                                    onInitialToCash: () {},
                                    onInitialToOnline: () {},
                                    onSave: _saveAccessory,
                                    onSaveDraft: _saveAsDraft,
                                    hideImei: true,
                                  ),
                                _ServiceForm(
                                  formKey: _formService,
                                  workMode: _serviceMode,
                                  onWorkModeChanged: (m) =>
                                      setState(() => _serviceMode = m),
                                  supplierId: _serviceSupplierId,
                                  onSupplierChanged: (id) =>
                                      setState(() => _serviceSupplierId = id),
                                  supplierOtherName: _supplierOtherName,
                                  desc: _serviceDesc,
                                  jobTotal: _serviceJobTotal,
                                  supplierAmount: _supplierAmount,
                                  jobTotalAmount: _jobTotalAmount,
                                  serviceCash: _serviceCash,
                                  serviceOnline: _serviceOnline,
                                  customerName: _customerName,
                                  customerPhone: _customerPhone,
                                  customerAddress: _customerAddress,
                                  supplierBillTotal: _supplierBillTotal,
                                  partialMode: _servicePartialMode,
                                  onPartialModeChanged: (v) =>
                                      setState(() => _servicePartialMode = v),
                                  onServiceAllCash: _jobTotalAmount > 0
                                      ? _fillServiceAllCash
                                      : null,
                                  onServiceAllOnline: _jobTotalAmount > 0
                                      ? _fillServiceAllOnline
                                      : null,
                                  onViewInvoice: _canPreviewServiceInvoice
                                      ? _previewServiceInvoice
                                      : null,
                                  onSave: _saveService,
                                  onSaveDraft: _saveAsDraft,
                                ),
                              ],
                            ),
                          ),
                        ],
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

class _SalesPageHeader extends StatelessWidget {
  const _SalesPageHeader({
    required this.t,
    required this.onViewDrafts,
    required this.onNewBill,
  });

  final TextTheme t;
  final VoidCallback onViewDrafts;
  final VoidCallback onNewBill;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final draftCount = store.drafts.length;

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
                color: AppTheme.accent.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            Icons.receipt_long_rounded,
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
                'New sale',
                style: t.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Retail: initial + EMI equals bill; split upfront as cash vs online. Service: cash + online.',
                style: t.bodyMedium?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              onPressed: onNewBill,
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              label: const Text('New bill'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Badge.count(
              count: draftCount,
              isLabelVisible: draftCount > 0,
              backgroundColor: AppTheme.accentDeep,
              child: OutlinedButton.icon(
                onPressed: onViewDrafts,
                icon: const Icon(Icons.folder_special_rounded, size: 20),
                label: const Text('Drafts'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PremiumSalesTabs extends StatelessWidget {
  const _PremiumSalesTabs({required this.controller});

  final TabController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: _TabPill(
                  label: 'Mobile',
                  icon: Icons.phone_android_rounded,
                  selected: controller.index == 0,
                  onTap: () => controller.animateTo(0),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabPill(
                  label: 'Accessories',
                  icon: Icons.headphones_rounded,
                  selected: controller.index == 1,
                  onTap: () => controller.animateTo(1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TabPill(
                  label: 'Service',
                  icon: Icons.handyman_outlined,
                  selected: controller.index == 2,
                  onTap: () => controller.animateTo(2),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? AppTheme.card : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.cardBorderLite : Colors.transparent,
              width: 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected ? AppTheme.accentDeep : AppTheme.textSecondaryLight,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: t.titleSmall?.copyWith(
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                    color: selected
                        ? AppTheme.accentDeep
                        : AppTheme.textSecondaryLight,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BillTotalBanner extends StatelessWidget {
  const _BillTotalBanner({required this.amount, this.label = 'Bill total'});

  final double amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (amount <= 0) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brandTint, AppTheme.card],
        ),
        border: Border.all(color: AppTheme.cardBorderLite, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.payments_rounded, color: AppTheme.accentDeep, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: t.labelLarge?.copyWith(
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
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

class _MobilePaymentChips extends StatelessWidget {
  const _MobilePaymentChips({
    required this.onFullPayCash,
    required this.onFullPayOnline,
    required this.onAllEmi,
    required this.onInitialToCash,
    required this.onInitialToOnline,
  });

  final VoidCallback? onFullPayCash;
  final VoidCallback? onFullPayOnline;
  final VoidCallback? onAllEmi;
  final VoidCallback onInitialToCash;
  final VoidCallback onInitialToOnline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: onFullPayCash,
              icon: Icon(
                Icons.payments_rounded,
                size: 18,
                color: AppTheme.accentDeep,
              ),
              label: const Text('Full pay · cash'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accentDeep,
                side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onFullPayOnline,
              icon: Icon(
                Icons.wifi_tethering_rounded,
                size: 18,
                color: AppTheme.accentDeep,
              ),
              label: const Text('Full pay · online'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accentDeep,
                side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            if (onAllEmi != null)
              OutlinedButton.icon(
                onPressed: onAllEmi,
                icon: Icon(
                  Icons.calendar_month_rounded,
                  size: 18,
                  color: AppTheme.accentDeep,
                ),
                label: const Text('All EMI'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accentDeep,
                  side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: onInitialToCash,
              icon: Icon(
                Icons.savings_outlined,
                size: 18,
                color: AppTheme.accentDeep,
              ),
              label: const Text('Upfront → cash'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accentDeep,
                side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: onInitialToOnline,
              icon: Icon(
                Icons.smartphone_outlined,
                size: 18,
                color: AppTheme.accentDeep,
              ),
              label: const Text('Upfront → online'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.accentDeep,
                side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickSplitChips extends StatelessWidget {
  const _QuickSplitChips({
    required this.onAllCash,
    required this.onAllOnline,
  });

  final VoidCallback? onAllCash;
  final VoidCallback? onAllOnline;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: onAllCash,
          icon: Icon(
            Icons.payments_rounded,
            size: 18,
            color: AppTheme.accentDeep,
          ),
          label: const Text('All cash'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.accentDeep,
            side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: onAllOnline,
          icon: Icon(
            Icons.wifi_tethering_rounded,
            size: 18,
            color: AppTheme.accentDeep,
          ),
          label: const Text('All online'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.accentDeep,
            side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _CustomerFields extends StatelessWidget {
  const _CustomerFields({
    required this.name,
    required this.phone,
    required this.address,
  });

  final TextEditingController name;
  final TextEditingController phone;
  final TextEditingController address;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel(
          title: 'Customer',
          subtitle: 'Name and phone are required; address is optional.',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Customer name',
            prefixIcon: Icon(Icons.person_outline_rounded),
          ),
          validator: _validateCustomerName,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone number',
            hintText: '10+ digits',
            prefixIcon: Icon(Icons.phone_outlined),
          ),
          validator: _validateCustomerPhone,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: address,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Address (optional)',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}


class _LineSourceToggle extends StatelessWidget {
  const _LineSourceToggle({
    required this.sourceTab,
    required this.onChanged,
  });

  final String sourceTab;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final isMyself = sourceTab == 'myself';
    return Row(
      children: [
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onChanged('myself'),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: isMyself ? AppTheme.brandTint : AppTheme.card,
                  border: Border.all(
                    color: isMyself
                        ? AppTheme.accent.withValues(alpha: 0.35)
                        : AppTheme.cardBorderLite,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.storefront_outlined,
                      size: 20,
                      color: isMyself
                          ? AppTheme.accentDeep
                          : AppTheme.textSecondaryLight,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Myself',
                      style: t.titleSmall?.copyWith(
                        fontWeight: isMyself ? FontWeight.w900 : FontWeight.w600,
                        color: isMyself
                            ? AppTheme.accentDeep
                            : AppTheme.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onChanged('near_shop'),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: !isMyself ? AppTheme.brandTint : AppTheme.card,
                  border: Border.all(
                    color: !isMyself
                        ? AppTheme.accent.withValues(alpha: 0.35)
                        : AppTheme.cardBorderLite,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.near_me_outlined,
                      size: 22,
                      color: !isMyself
                          ? AppTheme.accentDeep
                          : AppTheme.textSecondaryLight,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Near shop',
                        textAlign: TextAlign.center,
                        style: t.titleSmall?.copyWith(
                          fontWeight: !isMyself ? FontWeight.w900 : FontWeight.w600,
                          color: !isMyself
                              ? AppTheme.accentDeep
                              : AppTheme.textSecondaryLight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileForm extends StatelessWidget {
  const _MobileForm({
    required this.formKey,
    required this.sourceTab,
    required this.onSourceTabChanged,
    required this.manualCategory,
    required this.manualBrand,
    required this.manualProduct,
    required this.manualColor,
    required this.onManualCategoryChanged,
    required this.catalog,
    required this.categoryId,
    required this.brandId,
    required this.productId,
    required this.color,
    required this.imei1,
    required this.imei2,
    required this.phoneCondition,
    required this.partialMode,
    required this.paidSoFar,
    required this.onCategoryChanged,
    required this.onBrandChanged,
    required this.onProductChanged,
    required this.onColorChanged,
    required this.onPhoneConditionChanged,
    required this.onPartialModeChanged,
    required this.invoiceLines,
    required this.onRemoveLine,
    required this.onAddLine,
    required this.name,
    required this.qty,
    required this.price,
    required this.discount,
    required this.subtotal,
    required this.discountApplied,
    required this.totalBeforeDiscount,
    required this.gstRate,
    required this.gstAmount,
    required this.grandTotal,
    required this.onViewInvoice,
    required this.initial,
    required this.cash,
    required this.online,
    required this.emi,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.onSave,
    required this.onSaveDraft,
    this.onFullPayCash,
    this.onFullPayOnline,
    this.onAllEmi,
    required this.onInitialToCash,
    required this.onInitialToOnline,
    this.hideImei = false,
  });

  final GlobalKey<FormState> formKey;
  final String sourceTab;
  final ValueChanged<String> onSourceTabChanged;
  final TextEditingController manualCategory;
  final TextEditingController manualBrand;
  final TextEditingController manualProduct;
  final TextEditingController manualColor;
  final ValueChanged<String> onManualCategoryChanged;
  final ProductCatalogSource catalog;
  final String categoryId;
  final String brandId;
  final String productId;
  final String color;
  final TextEditingController imei1;
  final TextEditingController imei2;
  final String phoneCondition;
  final bool partialMode;
  final double paidSoFar;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onBrandChanged;
  final ValueChanged<CatalogProduct> onProductChanged;
  final ValueChanged<String> onColorChanged;
  final ValueChanged<String> onPhoneConditionChanged;
  final ValueChanged<bool> onPartialModeChanged;
  final List<MobileInvoiceLine> invoiceLines;
  final ValueChanged<int> onRemoveLine;
  final VoidCallback onAddLine;
  final TextEditingController name;
  final TextEditingController qty;
  final TextEditingController price;
  final TextEditingController discount;
  final double subtotal;
  final double discountApplied;
  final double totalBeforeDiscount;
  final double gstRate;
  final double gstAmount;
  final double grandTotal;
  final VoidCallback onViewInvoice;
  final TextEditingController initial;
  final TextEditingController cash;
  final TextEditingController online;
  final TextEditingController emi;
  final TextEditingController customerName;
  final TextEditingController customerPhone;
  final TextEditingController customerAddress;
  final Future<void> Function() onSave;
  final Future<void> Function() onSaveDraft;
  final VoidCallback? onFullPayCash;
  final VoidCallback? onFullPayOnline;
  final VoidCallback? onAllEmi;
  final VoidCallback onInitialToCash;
  final VoidCallback onInitialToOnline;
  final bool hideImei;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final brands = categoryId.isEmpty
        ? <ProductBrand>[]
        : catalog.brandsForCategory(categoryId);
    final products = categoryId.isEmpty
        ? <CatalogProduct>[]
        : catalog.productsForCategory(categoryId, brandId: brandId);
    final isNearShop = sourceTab == 'near_shop';
    final currentCategoryId = isNearShop
        ? _guessCategoryIdFromManual(manualCategory.text)
        : categoryId;
    final isPhoneCategory =
        currentCategoryId == 'phones' || currentCategoryId == 'feature';

    final selectedProduct = (!isNearShop && productId.isNotEmpty)
        ? products.where((p) => p.id == productId).firstOrNull
        : null;
    final availableColors = selectedProduct?.colors ?? <String>[];

    return RefreshIndicator(
      onRefresh: () => context.read<ShopStore>().reload(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CustomerFields(
                name: customerName,
                phone: customerPhone,
                address: customerAddress,
              ),
              const SizedBox(height: 20),
              _LineSourceToggle(
                sourceTab: sourceTab,
                onChanged: onSourceTabChanged,
              ),
              const SizedBox(height: 20),
              const SizedBox(height: 20),
              const _SectionLabel(
                title: 'New items (retail invoice)',
                subtitle:
                    'Add lines, then 18% GST on subtotal. Discount is ₹ off after GST.',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.brandTint,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorderLite, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: AppTheme.accentDeep,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Demo inventory. Replace DemoProductCatalog with your catalog API when ready.',
                        style: t.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryLight,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (!isNearShop) ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey<String>('mobile_cat_$categoryId'),
                    initialValue: categoryId.isEmpty ? null : categoryId,
                    decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: [
                    for (final c in catalog.categories)
                      DropdownMenuItem<String>(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) {
                    if (v != null) onCategoryChanged(v);
                  },
                ),
                if (brands.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey<String>('mobile_brand_${categoryId}_$brandId'),
                    initialValue: brandId.isNotEmpty && brands.any((b) => b.id == brandId)
                        ? brandId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Brand',
                      prefixIcon: Icon(Icons.branding_watermark_outlined),
                    ),
                    items: [
                      for (final b in brands)
                        DropdownMenuItem<String>(value: b.id, child: Text(b.name)),
                    ],
                    onChanged: (v) {
                      if (v != null) onBrandChanged(v);
                    },
                  ),
                ],
                const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey<String>(
                        'mobile_prod_${categoryId}_${brandId}_$productId'),
                    initialValue: productId.isNotEmpty && products.any((e) => e.id == productId)
                        ? productId
                        : null,
                    decoration: const InputDecoration(
                    labelText: 'Product / accessory',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                  items: [
                    for (final p in products)
                      DropdownMenuItem<String>(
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
                    final match = products.where((e) => e.id == v);
                    if (match.isEmpty) return;
                    onProductChanged(match.first);
                  },
                ),
              ] else ...[
                TextFormField(
                  controller: manualCategory,
                  textCapitalization: TextCapitalization.words,
                  onChanged: onManualCategoryChanged,
                  decoration: const InputDecoration(
                    labelText: 'Category (manual)',
                    prefixIcon: Icon(Icons.category_outlined),
                    hintText: 'e.g. Smart Phones',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: manualBrand,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Brand (manual)',
                    prefixIcon: Icon(Icons.branding_watermark_outlined),
                    hintText: 'e.g. Samsung',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: manualProduct,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Product name (manual)',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                    hintText: 'e.g. Galaxy S21 Ultra',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: manualColor,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Color (manual)',
                    prefixIcon: Icon(Icons.color_lens_outlined),
                    hintText: 'e.g. Phantom Black',
                  ),
                ),
              ],
              if (!hideImei && availableColors.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey<String>('mobile_color_${productId}_$color'),
                  initialValue: availableColors.contains(color)
                      ? color
                      : availableColors.first,
                  decoration: const InputDecoration(
                    labelText: 'Color',
                    prefixIcon: Icon(Icons.color_lens_outlined),
                  ),
                  items: [
                    for (final c in availableColors)
                      DropdownMenuItem<String>(value: c, child: Text(c)),
                  ],
                  onChanged: (v) {
                    if (v != null) onColorChanged(v);
                  },
                ),
              ],
              if (!hideImei && (isPhoneCategory || isNearShop)) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey<String>('mobile_cond_${productId}_$phoneCondition'),
                  initialValue: phoneCondition,
                  decoration: const InputDecoration(
                    labelText: 'Condition',
                    prefixIcon: Icon(Icons.star_outline_rounded),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'new', child: Text('New')),
                    DropdownMenuItem(
                        value: 'second_hand', child: Text('Second-hand')),
                  ],
                  onChanged: (v) {
                    if (v != null) onPhoneConditionChanged(v);
                  },
                ),
              ],
              if (!hideImei && (isPhoneCategory || isNearShop)) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: imei1,
                        keyboardType: TextInputType.number,
                        maxLength: 15,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'IMEI 1',
                          hintText: '15 digits',
                          prefixIcon: Icon(Icons.fingerprint_rounded),
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: imei2,
                        keyboardType: TextInputType.number,
                        maxLength: 15,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'IMEI 2 (optional)',
                          hintText: 'Dual-SIM',
                          prefixIcon: Icon(Icons.sim_card_outlined),
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Line item name (editable)',
                  hintText: 'Adjust wording if needed',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qty,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Quantity'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Unit price (₹)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onAddLine,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add to invoice'),
              ),
              if (invoiceLines.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Invoice lines',
                  style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                ...List<Widget>.generate(invoiceLines.length, (i) {
                  final line = invoiceLines[i];
                  final lineAmt = roundMoney(line.quantity * line.unitPrice);
                  final extras = <String>[
                    if (line.brandName != null) line.brandName!,
                    if (line.color != null && line.color!.isNotEmpty) line.color!,
                    if (line.phoneCondition == 'second_hand') 'Second-hand',
                    if (line.imei1 != null && line.imei1!.isNotEmpty)
                      'IMEI1: ${line.imei1}',
                    if (line.imei2 != null && line.imei2!.isNotEmpty)
                      'IMEI2: ${line.imei2}',
                  ];
                  final subtitleStr =
                      '${line.quantity} × ${formatMoney(line.unitPrice)}'
                      '${extras.isNotEmpty ? '  ·  ${extras.join("  ·  ")}' : ''}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        title: Text(
                          line.productName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          subtitleStr,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(
                            color: AppTheme.textSecondaryLight,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatMoney(lineAmt),
                              style: t.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove line',
                              onPressed: () => onRemoveLine(i),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: discount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Discount (₹)',
                  hintText: 'Flat amount — reduces total after GST',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
              ),
              const SizedBox(height: 16),
              _MobileTaxSummaryCard(
                subtotal: subtotal,
                discountApplied: discountApplied,
                totalBeforeDiscount: totalBeforeDiscount,
                gstRate: gstRate,
                gstAmount: gstAmount,
                grandTotal: grandTotal,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: invoiceLines.isNotEmpty ? onViewInvoice : null,
                icon: const Icon(Icons.receipt_long_rounded, size: 20),
                label: const Text('View invoice'),
              ),
              const SizedBox(height: 22),
              _PartialPaymentToggle(
                value: partialMode,
                onChanged: onPartialModeChanged,
              ),
              if (grandTotal > 0.005) ...[
                const SizedBox(height: 12),
                _PaymentTargetBanner(
                  target: grandTotal,
                  current: paidSoFar,
                  allowPartial: partialMode,
                ),
              ],
              const SizedBox(height: 12),
              const _SectionLabel(
                title: 'Payment',
                subtitle:
                    'Initial + EMI = bill total; cash + online = that upfront. '
                    'You can also leave Initial/EMI empty and put the full amount in cash or online.',
              ),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: initial,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Initial / down payment (₹)',
                        hintText: 'Paid today before EMI',
                        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: emi,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'EMI / finance (₹)',
                        hintText: 'Financed amount',
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Split upfront between cash and online',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppTheme.textSecondaryLight,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: cash,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Cash (₹)',
                        hintText: 'Part of initial',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: online,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Online (₹)',
                        hintText: 'UPI / card',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _MobilePaymentChips(
                onFullPayCash: onFullPayCash,
                onFullPayOnline: onFullPayOnline,
                onAllEmi: onAllEmi,
                onInitialToCash: onInitialToCash,
                onInitialToOnline: onInitialToOnline,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: onSaveDraft,
                      icon: const Icon(Icons.drive_file_rename_outline_rounded,
                          size: 20),
                      label: const Text('Save draft'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.check_rounded, size: 22),
                      label: const Text('Save sale'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileTaxSummaryCard extends StatelessWidget {
  const _MobileTaxSummaryCard({
    required this.subtotal,
    required this.discountApplied,
    required this.totalBeforeDiscount,
    required this.gstRate,
    required this.gstAmount,
    required this.grandTotal,
  });

  final double subtotal;
  final double discountApplied;
  final double totalBeforeDiscount;
  final double gstRate;
  final double gstAmount;
  final double grandTotal;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pct = (gstRate * 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.brandTint, AppTheme.card],
        ),
        border: Border.all(color: AppTheme.cardBorderLite, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SummaryRow(label: 'Subtotal', value: formatMoney(subtotal), t: t),
          _SummaryRow(
            label: 'GST ($pct%)',
            value: formatMoney(gstAmount),
            t: t,
          ),
          if (discountApplied > 0.005) ...[
            _SummaryRow(
              label: 'Total before discount',
              value: formatMoney(totalBeforeDiscount),
              t: t,
            ),
            _SummaryRow(
              label: 'Discount (₹)',
              value: '− ${formatMoney(discountApplied)}',
              t: t,
              valueColor: AppTheme.accentDeep,
            ),
          ],
          const Divider(height: 20),
          Row(
            children: [
              Text(
                'Grand total',
                style: t.labelLarge?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                formatMoney(grandTotal),
                style: t.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.t,
    this.valueColor,
  });

  final String label;
  final String value;
  final TextTheme t;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: t.bodySmall?.copyWith(
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: t.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor ?? AppTheme.textPrimaryLight,
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceForm extends StatelessWidget {
  const _ServiceForm({
    required this.formKey,
    required this.workMode,
    required this.onWorkModeChanged,
    required this.supplierId,
    required this.onSupplierChanged,
    required this.supplierOtherName,
    required this.desc,
    required this.jobTotal,
    required this.supplierAmount,
    required this.jobTotalAmount,
    required this.serviceCash,
    required this.serviceOnline,
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.supplierBillTotal,
    required this.onSave,
    required this.onSaveDraft,
    required this.partialMode,
    required this.onPartialModeChanged,
    this.onServiceAllCash,
    this.onServiceAllOnline,
    this.onViewInvoice,
  });

  final GlobalKey<FormState> formKey;
  final ServiceWorkMode workMode;
  final ValueChanged<ServiceWorkMode> onWorkModeChanged;
  final String supplierId;
  final ValueChanged<String> onSupplierChanged;
  final TextEditingController supplierOtherName;
  final TextEditingController desc;
  final TextEditingController jobTotal;
  final TextEditingController supplierAmount;
  final double jobTotalAmount;
  final TextEditingController serviceCash;
  final TextEditingController serviceOnline;
  final TextEditingController customerName;
  final TextEditingController customerPhone;
  final TextEditingController customerAddress;
  final double supplierBillTotal;
  final Future<void> Function() onSave;
  final Future<void> Function() onSaveDraft;
  final bool partialMode;
  final ValueChanged<bool> onPartialModeChanged;
  final VoidCallback? onServiceAllCash;
  final VoidCallback? onServiceAllOnline;
  final VoidCallback? onViewInvoice;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: () => context.read<ShopStore>().reload(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CustomerFields(
                name: customerName,
                phone: customerPhone,
                address: customerAddress,
              ),
              const _SectionLabel(
                title: 'Service & labor',
                subtitle:
                    'Self: you buy parts and repair here. Third party: you send the device to another shop.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: desc,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Service description',
                  hintText: 'e.g. Display replacement · Software unlock',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter details' : null,
              ),
              const SizedBox(height: 16),
              Text(
                'How was this job done-',
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 10),
              SegmentedButton<ServiceWorkMode>(
                segments: const [
                  ButtonSegment<ServiceWorkMode>(
                    value: ServiceWorkMode.self,
                    label: Text('Self service'),
                    icon: Icon(Icons.handyman_outlined, size: 18),
                  ),
                  ButtonSegment<ServiceWorkMode>(
                    value: ServiceWorkMode.thirdParty,
                    label: Text('Third party'),
                    icon: Icon(Icons.store_mall_directory_outlined, size: 18),
                  ),
                ],
                selected: {workMode},
                onSelectionChanged: (Set<ServiceWorkMode> next) {
                  if (next.isEmpty) return;
                  onWorkModeChanged(next.first);
                },
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                key: ValueKey<String>('supplier_$supplierId'),
                initialValue: supplierId,
                decoration: const InputDecoration(
                  labelText: 'Supplier / partner',
                  prefixIcon: Icon(Icons.local_shipping_outlined),
                ),
                items: [
                  for (final o in DemoSuppliers.options)
                    DropdownMenuItem<String>(
                      value: o.id,
                      child: Text(
                        o.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) onSupplierChanged(v);
                },
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Choose supplier' : null,
              ),
              if (supplierId == 'other') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: supplierOtherName,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Supplier name',
                    hintText: 'Who supplied parts or did the repair-',
                  ),
                  validator: (v) {
                    if (supplierId != 'other') return null;
                    if (v == null || v.trim().isEmpty) return 'Enter name';
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 18),
              TextFormField(
                controller: jobTotal,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Total job amount (₹)',
                  hintText: 'Full job value (e.g. quote)',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'This full amount is what you record as the sale and what the customer pays (cash + online below). Supplier is tracked separately.',
                style: t.bodySmall?.copyWith(
                  color: AppTheme.textSecondaryLight,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 22),
              const _SectionLabel(
                title: 'Supplier bill / payable (optional)',
                subtitle:
                    'What you owe the supplier for parts or outsource. Pay from Expenses using the same supplier name when you settle.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: supplierAmount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Supplier bill (₹)',
                  hintText: '0 if none',
                ),
              ),
              if (supplierBillTotal > 0) ...[
                const SizedBox(height: 14),
                _BillTotalBanner(
                  label: 'Supplier payable recorded',
                  amount: supplierBillTotal,
                ),
              ],
              if (jobTotalAmount > 0) ...[
                const SizedBox(height: 18),
                _BillTotalBanner(
                  label: 'Total job amount (today’s sale)',
                  amount: jobTotalAmount,
                ),
                const SizedBox(height: 8),
                Text(
                  'Customer pays this full amount next — use cash only, online only, or both.',
                  style: t.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryLight,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              const _SectionLabel(
                title: 'Customer payment',
                subtitle:
                    'Total amount customer pays now. If Partial Payment is ON, they can pay less than the full amount.',
              ),
              const SizedBox(height: 12),
              _PartialPaymentToggle(
                value: partialMode,
                onChanged: onPartialModeChanged,
              ),
              if (jobTotalAmount > 0) ...[
                const SizedBox(height: 14),
                _PaymentTargetBanner(
                  target: jobTotalAmount,
                  current: roundMoney(
                    parseMoneyInput(serviceCash.text) +
                        parseMoneyInput(serviceOnline.text),
                  ),
                  allowPartial: partialMode,
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: serviceCash,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Cash received (₹)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: serviceOnline,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Online received (₹)',
                        hintText: 'UPI / card',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _QuickSplitChips(
                onAllCash: onServiceAllCash,
                onAllOnline: onServiceAllOnline,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onViewInvoice,
                icon: const Icon(Icons.receipt_long_rounded, size: 20),
                label: const Text('View invoice'),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton.icon(
                      onPressed: onSaveDraft,
                      icon: const Icon(Icons.drive_file_rename_outline_rounded,
                          size: 20),
                      label: const Text('Save draft'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: FilledButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.check_rounded, size: 22),
                      label: const Text('Save service sale'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartialPaymentToggle extends StatelessWidget {
  const _PartialPaymentToggle({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Partial payment',
                style: t.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimaryLight,
                ),
              ),
              Text(
                'Customer pays only part of the bill now.',
                style: t.bodySmall?.copyWith(
                  color: AppTheme.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _PaymentTargetBanner extends StatelessWidget {
  const _PaymentTargetBanner({
    required this.target,
    required this.current,
    required this.allowPartial,
  });
  final double target;
  final double current;
  final bool allowPartial;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final diff = roundMoney(target - current);
    final isMet = diff.abs() < 0.005;

    if (isMet) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFFECFDF5),
          border:
              Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                size: 18, color: Color(0xFF059669)),
            const SizedBox(width: 8),
            Text(
              'Fully paid: ${formatMoney(target)}',
              style: t.bodySmall?.copyWith(
                color: const Color(0xFF065F46),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    final color =
        allowPartial ? const Color(0xFFFFF7ED) : const Color(0xFFFEF2F2);
    final borderColor =
        allowPartial ? const Color(0xFFF97316) : const Color(0xFFEF4444);
    final iconColor =
        allowPartial ? const Color(0xFFEA580C) : const Color(0xFFDC2626);
    final textColor =
        allowPartial ? const Color(0xFF9A3412) : const Color(0xFF991B1B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color,
        border: Border.all(color: borderColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            allowPartial
                ? Icons.hourglass_bottom_rounded
                : Icons.info_outline_rounded,
            size: 18,
            color: iconColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              allowPartial
                  ? 'Pending: ${formatMoney(diff)} of ${formatMoney(target)}'
                  : 'Total must equal ${formatMoney(target)} (Remaining: ${formatMoney(diff)})',
              style: t.bodySmall?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftsSheet extends StatelessWidget {
  const _DraftsSheet({required this.onSelect});
  final ValueChanged<BillDraft> onSelect;

  void _viewDraftInvoice(BuildContext context, BillDraft draft) {
    final Map<String, dynamic> data = jsonDecode(draft.dataJson);
    final customerName = data['customerName'] as String?;
    final customerPhone = data['customerPhone'] as String?;
    final customerAddress = data['customerAddress'] as String?;

    if (draft.type == 'service') {
      final desc = data['desc'] as String? ?? '';
      final jobTotal = double.tryParse(data['jobTotal']?.toString() ?? '') ?? 0.0;
      final cash = double.tryParse(data['cash']?.toString() ?? '') ?? 0.0;
      final online = double.tryParse(data['online']?.toString() ?? '') ?? 0.0;

      showServiceInvoiceSheet(
        context,
        data: ServiceInvoiceViewData(
          description: desc,
          totalAmount: jobTotal,
          paidCash: cash,
          paidOnline: online,
          customerName: customerName?.trim().isEmpty == true ? null : customerName?.trim(),
          customerPhone: customerPhone?.trim().isEmpty == true ? null : customerPhone?.trim(),
          customerAddress: customerAddress?.trim().isEmpty == true ? null : customerAddress?.trim(),
        ),
      );
    } else {
      // Sales or Accessory draft
      final lines = MobileInvoiceLine.decodeList(data['lines']);
      final discount = double.tryParse(data['discount']?.toString() ?? '') ?? 0.0;
      final initial = double.tryParse(data['initial']?.toString() ?? '') ?? 0.0;
      final emi = double.tryParse(data['emi']?.toString() ?? '') ?? 0.0;
      final cash = double.tryParse(data['cash']?.toString() ?? '') ?? 0.0;
      final online = double.tryParse(data['online']?.toString() ?? '') ?? 0.0;

      // Compute standard subtotal, GST and total
      final subtotal = lines.fold<double>(
        0,
        (a, b) => a + roundMoney(b.quantity * b.unitPrice),
      );
      final gstRate = 0.18; // _kMobileGstRate
      final gstAmount = roundMoney(subtotal * gstRate);
      final totalBeforeDiscount = roundMoney(subtotal + gstAmount);
      final discountApplied = discount > totalBeforeDiscount ? totalBeforeDiscount : discount;
      final grandTotal = roundMoney(totalBeforeDiscount - discountApplied);
      final pending = grandTotal - (cash + online + emi);

      showPremiumMobileInvoiceSheet(
        context,
        lines: lines,
        subtotal: subtotal,
        discount: discountApplied,
        gstRate: gstRate,
        gstAmount: gstAmount,
        grandTotal: grandTotal,
        paidCash: cash,
        paidOnline: online,
        paidEmi: emi,
        pendingAmount: pending > 0.005 ? pending : 0.0,
        customerName: customerName?.trim().isEmpty == true ? null : customerName?.trim(),
        customerPhone: (customerPhone == null || customerPhone.trim().isEmpty) ? null : _digitsOnlyPhone(customerPhone),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ShopStore>();
    final drafts = store.drafts;
    final t = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        top: 12,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.cardBorderLite,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                "Saved Drafts",
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Text(
                "${drafts.length} items",
                style:
                    t.bodySmall?.copyWith(color: AppTheme.textSecondaryLight),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (drafts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(Icons.folder_open_rounded,
                      size: 48, color: AppTheme.cardBorderLite),
                  const SizedBox(height: 12),
                  Text(
                    "No drafts saved yet",
                    style: t.bodyMedium?.copyWith(
                        color: AppTheme.textSecondaryLight),
                  ),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: drafts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final d = drafts[i];
                  final isService = d.type == "service";
                  final isAccessory = d.type == "accessory";
                  return Material(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      onTap: () => onSelect(d),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isService
                              ? const Color(0xFFF0F9FF)
                              : (isAccessory
                                  ? const Color(0xFFF5F3FF)
                                  : const Color(0xFFFDF2F8)),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isService
                              ? Icons.build_circle_rounded
                              : (isAccessory
                                  ? Icons.headphones_rounded
                                  : Icons.shopping_bag_rounded),
                          color: isService
                              ? const Color(0xFF0369A1)
                              : (isAccessory
                                  ? const Color(0xFF6D28D9)
                                  : const Color(0xFFBE185D)),
                          size: 24,
                        ),
                      ),
                      title: Text(
                        d.title,
                        style:
                            t.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        "${isService ? "Service" : (isAccessory ? "Accessories" : "Sales")} · ${timeAgo(d.at)}",
                        style: t.bodySmall?.copyWith(
                            color: AppTheme.textSecondaryLight),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                            color: AppTheme.accentDeep,
                            tooltip: 'View & Download PDF',
                            onPressed: () => _viewDraftInvoice(context, d),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 20),
                            color: AppTheme.expense,
                            tooltip: 'Delete Draft',
                            onPressed: () => store.deleteDraft(d.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  String timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return "Just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }
}
