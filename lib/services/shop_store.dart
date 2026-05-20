import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/shop_models.dart';
import '../utils/money.dart';

class ShopStore extends ChangeNotifier {
  ShopStore() {
    _load();
  }

  final _random = Random();

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}';

  List<SaleRecord> _sales = [];
  List<ExpenseRecord> _expenses = [];
  List<BillDraft> _drafts = [];
  List<ExchangeRecord> _exchanges = [];

  List<SaleRecord> get sales => List.unmodifiable(_sales);
  List<ExpenseRecord> get expenses => List.unmodifiable(_expenses);
  List<BillDraft> get drafts => List.unmodifiable(_drafts);
  List<ExchangeRecord> get exchanges => List.unmodifiable(_exchanges);

  double _initialCashBalance = 0.0;
  double _initialOnlineBalance = 0.0;

  double get initialCashBalance => _initialCashBalance;
  double get initialOnlineBalance => _initialOnlineBalance;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kDataKey);
    final snap = ShopSnapshot.decode(raw);
    _sales = snap.sales;
    _expenses = snap.expenses;
    _drafts = snap.drafts;
    _exchanges = snap.exchanges;
    _initialCashBalance = snap.initialCashBalance;
    _initialOnlineBalance = snap.initialOnlineBalance;
    notifyListeners();
  }

  /// Reload sales and expenses from storage (e.g. pull-to-refresh).
  Future<void> reload() => _load();

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kDataKey,
      ShopSnapshot(
        sales: _sales,
        expenses: _expenses,
        drafts: _drafts,
        exchanges: _exchanges,
        initialCashBalance: _initialCashBalance,
        initialOnlineBalance: _initialOnlineBalance,
      ).encode(),
    );
  }

  Future<void> addExchange(ExchangeRecord record) async {
    _exchanges.add(record);
    if (record.type == 'Buy Old Device') {
      if (record.paidCash > 0 || record.paidOnline > 0) {
        _expenses.add(
          ExpenseRecord(
            id: _newId(),
            at: record.at,
            category: 'Exchange Buyback',
            paidCash: record.paidCash,
            paidOnline: record.paidOnline,
            note: 'Device: ${record.deviceModel} (Seller: ${record.customerName})',
          ),
        );
      }
    } else if (record.type == 'Exchange') {
      final totalVal = record.totalValue ?? 0.0;
      _expenses.add(
        ExpenseRecord(
          id: _newId(),
          at: record.at,
          category: 'Pure Exchange',
          paidCash: 0.0,
          paidOnline: 0.0,
          nonLiquidAmount: totalVal,
          note: 'Device swap: ${record.deviceModel} (Customer: ${record.customerName})',
        ),
      );
    }
    await _persist();
    notifyListeners();
  }


  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  List<SaleRecord> todaySales() => _sales.where((s) => _isToday(s.at)).toList();

  /// Todayâ€™s sales only, newest first (for Home history list).
  List<SaleRecord> todaySalesNewestFirst() {
    final list = List<SaleRecord>.from(todaySales());
    list.sort((a, b) => b.at.compareTo(a.at));
    return list;
  }

  String saleHeadlineFor(SaleRecord s) => _saleHeadline(s);

  String saleDetailLineFor(SaleRecord s) =>
      '${_customerPrefix(s)}${_saleDetail(s)} Â· ${_paymentDetail(s)}';

  String _customerPrefix(SaleRecord s) {
    final n = s.customerName?.trim();
    if (n == null || n.isEmpty) return '';
    return '$n Â· ';
  }

  List<ExpenseRecord> todayExpenses() =>
      _expenses.where((e) => _isToday(e.at)).toList();

  double todaySalesTotal() =>
      todaySales().fold<double>(0, (a, b) => a + b.total);

  /// Todayâ€™s retail total from **Mobile** only.
  double todayMobileSalesTotal() => todaySales()
      .where((s) => s.kind == SaleKind.mobile)
      .fold<double>(0, (a, b) => a + b.total);

  /// Todayâ€™s retail total from **Accessories** only.
  double todayAccessorySalesTotal() => todaySales()
      .where((s) => s.kind == SaleKind.accessory)
      .fold<double>(0, (a, b) => a + b.total);

  /// Todayâ€™s **service** billings â€” service charge total (Sales â†’ Service tab only).
  double todayMobileAccessorySalesTotal() =>
      todayMobileSalesTotal() + todayAccessorySalesTotal();

  double todayServiceSalesTotal() => todaySales()
      .where((s) => s.kind == SaleKind.service)
      .fold<double>(0, (a, b) => a + b.total);

  /// Lifetime cash received from **all** recorded sales (every day, persisted data).
  double allTimeCashFromSales() =>
      _sales.fold<double>(0, (a, b) => a + b.paidCash);

  /// Lifetime cash paid out via **all** recorded expenses.
  double allTimeCashExpenseOut() =>
      _expenses.fold<double>(0, (a, b) => a + b.paidCash);

  /// Lifetime cash paid **to** suppliers / partners (service sales).
  double allTimeSupplierCashPaidOut() =>
      _sales.fold<double>(0, (a, b) => a + b.supplierPaidCash);

  /// Cash position for the KPI: **customer cash received** on all sales minus **cash expenses** plus opening offset.
  /// Supplier/partner payouts are stored on each service sale but are **not** netted here so
  /// the number matches â€œcash from customersâ€  (e.g. â‚¹5,000 cash + â‚¹5,000 online â†’ cash KPI +5,000).
  double netCashBalance() =>
      _initialCashBalance + allTimeCashFromSales() - allTimeCashExpenseOut();

  /// Lifetime online / UPI / card received from **all** recorded sales.
  double allTimeOnlineFromSales() =>
      _sales.fold<double>(0, (a, b) => a + b.paidOnline);

  /// Lifetime online paid out via **all** recorded expenses.
  double allTimeOnlineExpenseOut() =>
      _expenses.fold<double>(0, (a, b) => a + b.paidOnline);

  /// Lifetime online paid **to** suppliers / partners (service sales).
  double allTimeSupplierOnlinePaidOut() =>
      _sales.fold<double>(0, (a, b) => a + b.supplierPaidOnline);

  /// Lifetime amount recorded as EMI / finance (mobile sales).
  double allTimeEmiFromSales() =>
      _sales.fold<double>(0, (a, b) => a + b.paidEmi);

  /// EMI / finance on **todayâ€™s** mobile sales only.
  double todayEmiFromSales() => todaySales()
      .where((s) => s.kind == SaleKind.mobile)
      .fold<double>(0, (a, b) => a + b.paidEmi);

  /// Online + EMI from customers minus online expenses plus opening offset (supplier online payouts not netted here).
  double netOnlineBalance() =>
      _initialOnlineBalance +
      allTimeOnlineFromSales() +
      allTimeEmiFromSales() -
      allTimeOnlineExpenseOut();

  /// Adjust current Cash balance to a custom amount by setting the opening offset
  Future<void> adjustCashBalance(double newTotalCash) async {
    final currentTransactions = allTimeCashFromSales() - allTimeCashExpenseOut();
    _initialCashBalance = newTotalCash - currentTransactions;
    await _persist();
    notifyListeners();
  }

  /// Adjust current Online balance to a custom amount by setting the opening offset
  Future<void> adjustOnlineBalance(double newTotalOnline) async {
    final currentTransactions = allTimeOnlineFromSales() + allTimeEmiFromSales() - allTimeOnlineExpenseOut();
    _initialOnlineBalance = newTotalOnline - currentTransactions;
    await _persist();
    notifyListeners();
  }

  double todayExpenseTotal() =>
      todayExpenses().fold<double>(0, (a, b) => a + b.amount);

  /// All-time retail total (Mobile & Accessories + Spare Parts).
  double allTimeSalesTotal() => _sales
      .where((s) => s.kind != SaleKind.service)
      .fold<double>(0, (a, b) => a + b.total);

  /// All-time service charge total.
  double allTimeServiceTotal() => _sales
      .where((s) => s.kind == SaleKind.service)
      .fold<double>(0, (a, b) => a + b.total);

  /// All-time total expenses.
  double allTimeExpenseTotal() =>
      _expenses.fold<double>(0, (a, b) => a + b.amount);

  /// Total unpaid pending from customers â€” across all mobile and accessory sales.
  double totalPendingAmount() => _sales
      .where((s) => s.kind == SaleKind.mobile || s.kind == SaleKind.accessory)
      .fold<double>(0, (a, b) => a + b.pendingAmount);

  /// Today's pending (partial payments not yet collected).
  double todayPendingAmount() => todaySales()
      .where((s) => s.kind == SaleKind.mobile || s.kind == SaleKind.accessory)
      .fold<double>(0, (a, b) => a + b.pendingAmount);



  double allTimeMobileSalesTotal() => _sales
      .where((s) => s.kind == SaleKind.mobile)
      .fold<double>(0, (a, b) => a + b.total);

  double allTimeAccessorySalesTotal() => _sales
      .where((s) => s.kind == SaleKind.accessory)
      .fold<double>(0, (a, b) => a + b.total);

  SaleRecord? saleById(String id) {
    for (final s in _sales) {
      if (s.id == id) return s;
    }
    return null;
  }

  ExpenseRecord? expenseById(String id) {
    for (final e in _expenses) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Unpaid supplier balance for [supplierDisplayName] (case-insensitive, trim),
  /// from service sales: `sum(supplierTotal - supplierPaidCash - supplierPaidOnline)`.
  double supplierOutstandingBalance(String supplierDisplayName) {
    final key = supplierDisplayName.trim().toLowerCase();
    if (key.isEmpty) return 0;
    var sum = 0.0;
    for (final s in _sales) {
      if (s.kind != SaleKind.service) continue;
      final n = s.supplierName?.trim().toLowerCase() ?? '';
      if (n != key) continue;
      sum += roundMoney(
        s.supplierTotal - s.supplierPaidCash - s.supplierPaidOnline,
      );
    }
    return roundMoney(sum);
  }

  /// Records an expense and applies cash/online toward outstanding supplier bills on
  /// matching service sales (oldest job first). Application never exceeds recorded [SaleRecord.supplierTotal].
  Future<void> addExpenseWithSupplierAllocation({
    required String category,
    required double paidCash,
    required double paidOnline,
    String? note,
    String? supplierPayeeName,
  }) async {
    final n = supplierPayeeName?.trim();
    await addExpense(
      category: category,
      paidCash: paidCash,
      paidOnline: paidOnline,
      note: note,
    );
    if (n != null && n.isNotEmpty) {
      _allocateSupplierPaymentToSales(n, paidCash, paidOnline);
      await _persist();
      notifyListeners();
    }
  }

  void _allocateSupplierPaymentToSales(
    String supplierDisplayName,
    double cashIn,
    double onlineIn,
  ) {
    final key = supplierDisplayName.trim().toLowerCase();
    var rc = roundMoney(cashIn);
    var ro = roundMoney(onlineIn);

    final idx = <int>[];
    for (var i = 0; i < _sales.length; i++) {
      final s = _sales[i];
      if (s.kind != SaleKind.service) continue;
      final n = s.supplierName?.trim().toLowerCase() ?? '';
      if (n != key) continue;
      idx.add(i);
    }
    idx.sort((a, b) => _sales[a].at.compareTo(_sales[b].at));

    for (final i in idx) {
      if (rc <= 0.005 && ro <= 0.005) break;
      var s = _sales[i];
      var owed = roundMoney(
        s.supplierTotal - s.supplierPaidCash - s.supplierPaidOnline,
      );
      if (owed <= 0.005) continue;

      final addC = rc > owed ? owed : rc;
      if (addC > 0.005) {
        rc = roundMoney(rc - addC);
        s = s.copyWith(
          supplierPaidCash: roundMoney(s.supplierPaidCash + addC),
        );
        _sales[i] = s;
      }

      owed = roundMoney(
        s.supplierTotal - s.supplierPaidCash - s.supplierPaidOnline,
      );
      if (owed <= 0.005) continue;

      final addO = ro > owed ? owed : ro;
      if (addO > 0.005) {
        ro = roundMoney(ro - addO);
        _sales[i] = s.copyWith(
          supplierPaidOnline: roundMoney(s.supplierPaidOnline + addO),
        );
      }
    }
  }

  /// Combined timeline for **today only** (newest first).
  List<HistoryLine> todayHistory() {
    final lines = <HistoryLine>[];
    for (final s in todaySales()) {
      lines.add(
        HistoryLine(
          recordId: s.id,
          at: s.at,
          kind: HistoryLineKind.sale,
          headline: _saleHeadline(s),
          detail: saleDetailLineFor(s),
          amount: s.total,
          signedAmount: s.total,
          pendingAmount: s.pendingAmount,
          saleKind: s.kind,
          customerName: s.customerName,
          supplierName: s.supplierName,
          quantity: s.quantity,
        ),
      );
    }
    for (final e in todayExpenses()) {
      lines.add(
        HistoryLine(
          recordId: e.id,
          at: e.at,
          kind: HistoryLineKind.expense,
          headline: 'Expense Â· ${e.category}',
          detail: _expenseDetail(e),
          amount: e.amount,
          signedAmount: -e.amount,
        ),
      );
    }
    lines.sort((a, b) => b.at.compareTo(a.at));
    return lines;
  }

  /// Full timeline of all sales and expenses.
  List<HistoryLine> allTimeHistory() {
    final lines = <HistoryLine>[];
    for (final s in _sales) {
      lines.add(
        HistoryLine(
          recordId: s.id,
          at: s.at,
          kind: HistoryLineKind.sale,
          headline: _saleHeadline(s),
          detail: _saleDetail(s),
          amount: s.total,
          signedAmount: s.total,
          pendingAmount: s.pendingAmount,
          saleKind: s.kind,
          customerName: s.customerName,
          supplierName: s.supplierName,
          quantity: s.quantity,
        ),
      );
    }
    for (final e in _expenses) {
      lines.add(
        HistoryLine(
          recordId: e.id,
          at: e.at,
          kind: HistoryLineKind.expense,
          headline: 'Expense Â· ${e.category}',
          detail: _expenseDetail(e),
          amount: e.amount,
          signedAmount: -e.amount,
        ),
      );
    }
    lines.sort((a, b) => b.at.compareTo(a.at));
    return lines;
  }

  String _saleHeadline(SaleRecord s) {
    switch (s.kind) {
      case SaleKind.mobile:
        return 'Sale Â· Mobile';
      case SaleKind.accessory:
        return 'Sale Â· Accessory';
      case SaleKind.sparePart:
        return 'Sale Â· Spare part';
      case SaleKind.service:
        final m = s.serviceMode;
        if (m == null) return 'Sale Â· Service';
        return m == ServiceWorkMode.self
            ? 'Sale Â· Service Â· Self'
            : 'Sale Â· Service Â· Third party';
    }
  }

  String _saleDetail(SaleRecord s) {
    switch (s.kind) {
      case SaleKind.mobile:
      case SaleKind.accessory:
        final q = s.quantity ?? 0;
        final u = s.unitPrice;
        return '$q Ã— ${u?.toStringAsFixed(2) ?? 'â€”'} Â· ${s.title}';
      case SaleKind.sparePart:
        return s.title;
      case SaleKind.service:
        final m = s.serviceMode;
        final name = s.supplierName?.trim();
        final modePart = m == null
            ? ''
            : '${m == ServiceWorkMode.self ? 'Self' : 'Third party'} Â· ';
        final supPart = (name != null && name.isNotEmpty)
            ? 'Supplier: $name Â· '
            : '';
        return '$modePart$supPart${s.title}';
    }
  }

  String _expenseDetail(ExpenseRecord e) {
    final note = e.note?.trim();
    final pay =
        'Cash ${formatMoney(e.paidCash)} Â· Online ${formatMoney(e.paidOnline)}';
    if (note != null && note.isNotEmpty) {
      return '$note Â· $pay';
    }
    return pay;
  }

  String _paymentDetail(SaleRecord s) {
    if (s.kind == SaleKind.service && s.serviceMode != null) {
      final parts = <String>[];
      if (s.supplierTotal > 0.005) {
        parts.add('To supplier ${formatMoney(s.supplierTotal)}');
      }
      final collected = s.paidCash + s.paidOnline;
      parts.add(
        'Job ${formatMoney(s.total)} Â· Collected ${formatMoney(collected)} '
        '(Cash ${formatMoney(s.paidCash)} Â· Online ${formatMoney(s.paidOnline)})',
      );
      return parts.join(' Â· ');
    }
    final cash = 'Cash ${formatMoney(s.paidCash)}';
    final online = 'Online ${formatMoney(s.paidOnline)}';
    final pending = s.pendingAmount;
    String base;
    if (s.paidEmi > 0.005) {
      base = '$cash Â· $online Â· EMI ${formatMoney(s.paidEmi)}';
    } else {
      base = '$cash Â· $online';
    }
    if (pending > 0.005) {
      base += ' Â· â³ Pending ${formatMoney(pending)}';
    }
    return base;
  }

  Future<void> addMobileSale({
    required List<MobileInvoiceLine> lines,
    required double discountAmount,
    required double gstRate,
    required double gstAmount,
    required double grandTotal,
    required double paidCash,
    required double paidOnline,
    double paidEmi = 0,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    bool partialPayment = false,
  }) async {
    if (lines.isEmpty) return;
    final cn = customerName?.trim();
    final cp = customerPhone?.trim();
    final ca = customerAddress?.trim();
    final title = lines.length == 1
        ? lines.first.productName.trim()
        : '${lines.first.productName.trim()} + ${lines.length - 1} more';
    _sales.add(
      SaleRecord(
        id: _newId(),
        at: DateTime.now(),
        kind: SaleKind.mobile,
        title: title,
        quantity: lines.length == 1 ? lines.first.quantity : null,
        unitPrice: lines.length == 1 ? lines.first.unitPrice : null,
        total: grandTotal,
        paidCash: paidCash,
        paidOnline: paidOnline,
        paidEmi: paidEmi,
        customerName: (cn == null || cn.isEmpty) ? null : cn,
        customerPhone: (cp == null || cp.isEmpty) ? null : cp,
        customerAddress: (ca == null || ca.isEmpty) ? null : ca,
        invoiceLinesJson: MobileInvoiceLine.encodeList(lines),
        discountAmount: discountAmount,
        gstRate: gstRate,
        gstAmount: gstAmount,
        partialPayment: partialPayment,
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> addAccessorySale({
    required List<MobileInvoiceLine> lines,
    required double discountAmount,
    required double gstRate,
    required double gstAmount,
    required double grandTotal,
    required double paidCash,
    required double paidOnline,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    bool partialPayment = false,
  }) async {
    if (lines.isEmpty) return;
    final cn = customerName?.trim();
    final cp = customerPhone?.trim();
    final ca = customerAddress?.trim();
    final title = lines.length == 1
        ? lines.first.productName.trim()
        : '${lines.first.productName.trim()} + ${lines.length - 1} more';
    _sales.add(
      SaleRecord(
        id: _newId(),
        at: DateTime.now(),
        kind: SaleKind.accessory,
        title: title,
        quantity: lines.length == 1 ? lines.first.quantity : null,
        unitPrice: lines.length == 1 ? lines.first.unitPrice : null,
        total: grandTotal,
        paidCash: paidCash,
        paidOnline: paidOnline,
        customerName: (cn == null || cn.isEmpty) ? null : cn,
        customerPhone: (cp == null || cp.isEmpty) ? null : cp,
        customerAddress: (ca == null || ca.isEmpty) ? null : ca,
        invoiceLinesJson: MobileInvoiceLine.encodeList(lines),
        discountAmount: discountAmount,
        gstRate: gstRate,
        gstAmount: gstAmount,
        partialPayment: partialPayment,
      ),
    );
    await _persist();
    notifyListeners();
  }

  Future<void> addServiceSale({
    required String description,
    required ServiceWorkMode workMode,
    required String supplierName,
    /// Full job value â€” counted in todayâ€™s sales and stored as [SaleRecord.total].
    required double jobTotal,
    required double supplierTotal,
    required double servicePaidCash,
    required double servicePaidOnline,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    bool partialPayment = false,
  }) async {
    final cn = customerName?.trim();
    final cp = customerPhone?.trim();
    final ca = customerAddress?.trim();
    final sup = supplierTotal;
    _sales.add(
      SaleRecord(
        id: _newId(),
        at: DateTime.now(),
        kind: SaleKind.service,
        title: description.trim(),
        total: jobTotal,
        paidCash: servicePaidCash,
        paidOnline: servicePaidOnline,
        paidEmi: 0,
        serviceMode: workMode,
        supplierName: supplierName.trim().isEmpty ? null : supplierName.trim(),
        supplierTotal: sup,
        supplierPaidCash: 0,
        supplierPaidOnline: 0,
        customerName: (cn == null || cn.isEmpty) ? null : cn,
        customerPhone: (cp == null || cp.isEmpty) ? null : cp,
        customerAddress: (ca == null || ca.isEmpty) ? null : ca,
        partialPayment: partialPayment,
      ),
    );
    await _persist();
    notifyListeners();
  }


  Future<void> addExpense({
    required String category,
    required double paidCash,
    required double paidOnline,
    String? note,
  }) async {
    _expenses.add(
      ExpenseRecord(
        id: _newId(),
        at: DateTime.now(),
        category: category.trim(),
        paidCash: paidCash,
        paidOnline: paidOnline,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );
    await _persist();
    notifyListeners();
  }

  /// Collect a partial/remaining payment on an existing [SaleRecord].
  /// Adds [cash] and [online] to the existing [SaleRecord.paidCash] / [paidOnline].
  /// Automatically clears [SaleRecord.partialPayment] when fully settled.
  Future<void> collectRemainingPayment({
    required String saleId,
    required double cash,
    required double online,
  }) async {
    final i = _sales.indexWhere((s) => s.id == saleId);
    if (i < 0) return;
    final s = _sales[i];
    final newCash = roundMoney(s.paidCash + cash);
    final newOnline = roundMoney(s.paidOnline + online);
    final newPending = roundMoney(s.total - newCash - newOnline - s.paidEmi);
    _sales[i] = s.copyWith(
      paidCash: newCash,
      paidOnline: newOnline,
      // Clear partial flag only when fully paid.
      partialPayment: newPending > 0.005,
    );
    await _persist();
    notifyListeners();
  }

  /// Replace an existing sale (same [SaleRecord.id]). Updates cash/online/EMI KPIs from new payment fields.
  Future<void> updateSale(SaleRecord sale) async {
    final i = _sales.indexWhere((s) => s.id == sale.id);
    if (i < 0) return;
    _sales[i] = sale;
    await _persist();
    notifyListeners();
  }

  /// Remove a sale. Customer cash/online/EMI and supplier payouts drop accordingly.
  Future<void> deleteSale(String id) async {
    _sales.removeWhere((s) => s.id == id);
    await _persist();
    notifyListeners();
  }

  /// Replace an existing expense (same [ExpenseRecord.id]).
  Future<void> updateExpense(ExpenseRecord expense) async {
    final i = _expenses.indexWhere((e) => e.id == expense.id);
    if (i < 0) return;
    _expenses[i] = expense;
    await _persist();
    notifyListeners();
  }

  /// Remove an expense. Cash/online outflows are reversed in KPIs.
  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((e) => e.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> saveDraft({
    String? id,
    required String type,
    required String title,
    required String dataJson,
  }) async {
    if (id != null) {
      _drafts.removeWhere((d) => d.id == id);
    }
    _drafts.add(
      BillDraft(
        id: id ?? _newId(),
        at: DateTime.now(),
        type: type,
        title: title.isEmpty ? 'Untitled draft' : title,
        dataJson: dataJson,
      ),
    );
    // Sort drafts: newest first
    _drafts.sort((a, b) => b.at.compareTo(a.at));
    await _persist();
    notifyListeners();
  }

  Future<void> deleteDraft(String id) async {
    _drafts.removeWhere((d) => d.id == id);
    await _persist();
    notifyListeners();
  }
}


const _kDataKey = 'ms_shop_data_v1';
