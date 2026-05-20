import 'dart:convert';

enum SaleKind { mobile, accessory, sparePart, service }

/// How a service job was handled (spares from supplier vs outsourced repair).
enum ServiceWorkMode { self, thirdParty }

/// One row on a mobile & accessories invoice (multi-product bill).
class MobileInvoiceLine {
  const MobileInvoiceLine({
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    this.brandName,
    this.color,
    this.imei1,
    this.imei2,
    this.phoneCondition,
  });

  final String productName;
  final int quantity;
  final double unitPrice;

  /// Brand name (e.g. Samsung). Optional.
  final String? brandName;

  /// Color variant (e.g. Blue). Optional.
  final String? color;

  /// IMEI 1 — for phones. Optional.
  final String? imei1;

  /// IMEI 2 — dual-SIM phones. Optional.
  final String? imei2;

  /// 'new' | 'second_hand'. Optional.
  final String? phoneCondition;

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
    'productName': productName,
    'quantity': quantity,
    'unitPrice': unitPrice,
    if (brandName != null) 'brandName': brandName,
    if (color != null && color!.isNotEmpty) 'color': color,
    if (imei1 != null && imei1!.isNotEmpty) 'imei1': imei1,
    if (imei2 != null && imei2!.isNotEmpty) 'imei2': imei2,
    if (phoneCondition != null) 'phoneCondition': phoneCondition,
  };

  factory MobileInvoiceLine.fromJson(Map<String, dynamic> j) {
    return MobileInvoiceLine(
      productName: j['productName'] as String,
      quantity: (j['quantity'] as num).toInt(),
      unitPrice: (j['unitPrice'] as num).toDouble(),
      brandName: j['brandName'] as String?,
      color: j['color'] as String?,
      imei1: j['imei1'] as String?,
      imei2: j['imei2'] as String?,
      phoneCondition: j['phoneCondition'] as String?,
    );
  }

  static List<MobileInvoiceLine> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => MobileInvoiceLine.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static String encodeList(List<MobileInvoiceLine> lines) =>
      jsonEncode(lines.map((e) => e.toJson()).toList());
}


class SaleRecord {
  SaleRecord({
    required this.id,
    required this.at,
    required this.kind,
    required this.title,
    this.quantity,
    this.unitPrice,
    required this.total,
    required this.paidCash,
    required this.paidOnline,
    this.paidEmi = 0,
    this.serviceMode,
    this.supplierName,
    this.supplierTotal = 0,
    this.supplierPaidCash = 0,
    this.supplierPaidOnline = 0,
    this.customerName,
    this.customerPhone,
    this.customerAddress,
    this.invoiceLinesJson,
    this.discountAmount = 0,
    this.gstRate = 0,
    this.gstAmount = 0,
    this.partialPayment = false,
  });

  final String id;
  final DateTime at;
  final SaleKind kind;
  final String title;
  final int? quantity;
  final double? unitPrice;

  /// For retail: invoice total. For service: **your service charge** (customer bill).
  final double total;

  /// Customer payment: cash (service charge for [SaleKind.service]).
  final double paidCash;

  /// Customer payment: online (service charge for [SaleKind.service]).
  final double paidOnline;

  /// Amount financed / recorded via EMI partner (mobile sales).
  final double paidEmi;

  /// Set for [SaleKind.service] when using the extended service form.
  final ServiceWorkMode? serviceMode;

  /// Supplier / partner name (parts vendor or repair shop).
  final String? supplierName;

  /// Amount paid **to** supplier / partner (parts or outsource fee).
  final double supplierTotal;
  final double supplierPaidCash;
  final double supplierPaidOnline;

  /// Buyer / walk-in customer (optional in data; collected on sales forms).
  final String? customerName;
  final String? customerPhone;
  final String? customerAddress;

  final String? invoiceLinesJson;
  final double discountAmount;
  final double gstRate;
  final double gstAmount;


  /// Whether customer paid only partially at the time of sale.
  final bool partialPayment;

  /// Amount still pending from customer (total - cash - online - emi).
  double get pendingAmount {
    final paid = paidCash + paidOnline + paidEmi;
    final pending = total - paid;
    return pending > 0.005 ? pending : 0.0;
  }

  /// Shallow copy; use to update payment-to-supplier fields after a later expense payout.
  SaleRecord copyWith({
    String? id,
    DateTime? at,
    SaleKind? kind,
    String? title,
    int? quantity,
    double? unitPrice,
    double? total,
    double? paidCash,
    double? paidOnline,
    double? paidEmi,
    ServiceWorkMode? serviceMode,
    String? supplierName,
    double? supplierTotal,
    double? supplierPaidCash,
    double? supplierPaidOnline,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    String? invoiceLinesJson,
    double? discountAmount,
    double? gstRate,
    double? gstAmount,
    bool? partialPayment,
  }) {
    return SaleRecord(
      id: id ?? this.id,
      at: at ?? this.at,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      total: total ?? this.total,
      paidCash: paidCash ?? this.paidCash,
      paidOnline: paidOnline ?? this.paidOnline,
      paidEmi: paidEmi ?? this.paidEmi,
      serviceMode: serviceMode ?? this.serviceMode,
      supplierName: supplierName ?? this.supplierName,
      supplierTotal: supplierTotal ?? this.supplierTotal,
      supplierPaidCash: supplierPaidCash ?? this.supplierPaidCash,
      supplierPaidOnline: supplierPaidOnline ?? this.supplierPaidOnline,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerAddress: customerAddress ?? this.customerAddress,
      invoiceLinesJson: invoiceLinesJson ?? this.invoiceLinesJson,
      discountAmount: discountAmount ?? this.discountAmount,
      gstRate: gstRate ?? this.gstRate,
      gstAmount: gstAmount ?? this.gstAmount,
      partialPayment: partialPayment ?? this.partialPayment,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'kind': kind.name,
    'title': title,
    'quantity': quantity,
    'unitPrice': unitPrice,
    'total': total,
    'paidCash': paidCash,
    'paidOnline': paidOnline,
    'paidEmi': paidEmi,
    'serviceMode': serviceMode?.name,
    'supplierName': supplierName,
    'supplierTotal': supplierTotal,
    'supplierPaidCash': supplierPaidCash,
    'supplierPaidOnline': supplierPaidOnline,
    'customerName': customerName,
    'customerPhone': customerPhone,
    'customerAddress': customerAddress,
    'invoiceLinesJson': invoiceLinesJson,
    'discountAmount': discountAmount,
    'gstRate': gstRate,
    'gstAmount': gstAmount,
    'partialPayment': partialPayment,
  };

  static SaleRecord fromJson(Map<String, dynamic> j) {
    final total = (j['total'] as num).toDouble();
    final paidCash = (j['paidCash'] as num?)?.toDouble();
    final paidOnline = (j['paidOnline'] as num?)?.toDouble();
    final paidEmi = (j['paidEmi'] as num?)?.toDouble() ?? 0;
    final modeRaw = j['serviceMode'] as String?;
    final ServiceWorkMode? serviceMode = modeRaw != null
        ? ServiceWorkMode.values.byName(modeRaw)
        : null;
    final supplierName = j['supplierName'] as String?;
    final supplierTotal = (j['supplierTotal'] as num?)?.toDouble() ?? 0;
    final supplierPaidCash = (j['supplierPaidCash'] as num?)?.toDouble() ?? 0;
    final supplierPaidOnline =
        (j['supplierPaidOnline'] as num?)?.toDouble() ?? 0;
    final customerName = j['customerName'] as String?;
    final customerPhone = j['customerPhone'] as String?;
    final customerAddress = j['customerAddress'] as String?;
    final invoiceLinesJson = j['invoiceLinesJson'] as String?;
    final discountAmount = (j['discountAmount'] as num?)?.toDouble() ?? 0;
    final gstRate = (j['gstRate'] as num?)?.toDouble() ?? 0;
    final gstAmount = (j['gstAmount'] as num?)?.toDouble() ?? 0;
    final partialPayment = j['partialPayment'] as bool? ?? false;
    String kindStr = j['kind'] as String;
    if (kindStr == 'mobileAccessory') kindStr = 'mobile';
    final kind = SaleKind.values.byName(kindStr);

    if (paidCash == null && paidOnline == null) {
      return SaleRecord(
        id: j['id'] as String,
        at: DateTime.parse(j['at'] as String),
        kind: kind,
        title: j['title'] as String,
        quantity: j['quantity'] as int?,
        unitPrice: (j['unitPrice'] as num?)?.toDouble(),
        total: total,
        paidCash: total,
        paidOnline: 0,
        paidEmi: paidEmi,
        serviceMode: serviceMode,
        supplierName: supplierName,
        supplierTotal: supplierTotal,
        supplierPaidCash: supplierPaidCash,
        supplierPaidOnline: supplierPaidOnline,
        customerName: customerName,
        customerPhone: customerPhone,
        customerAddress: customerAddress,
        invoiceLinesJson: invoiceLinesJson,
        discountAmount: discountAmount,
        gstRate: gstRate,
        gstAmount: gstAmount,
        partialPayment: partialPayment,
      );
    }
    return SaleRecord(
      id: j['id'] as String,
      at: DateTime.parse(j['at'] as String),
      kind: kind,
      title: j['title'] as String,
      quantity: j['quantity'] as int?,
      unitPrice: (j['unitPrice'] as num?)?.toDouble(),
      total: total,
      paidCash: paidCash ?? 0,
      paidOnline: paidOnline ?? 0,
      paidEmi: paidEmi,
      serviceMode: serviceMode,
      supplierName: supplierName,
      supplierTotal: supplierTotal,
      supplierPaidCash: supplierPaidCash,
      supplierPaidOnline: supplierPaidOnline,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
      invoiceLinesJson: invoiceLinesJson,
      discountAmount: discountAmount,
      gstRate: gstRate,
      gstAmount: gstAmount,
      partialPayment: partialPayment,
    );
  }
}

class ExpenseRecord {
  ExpenseRecord({
    required this.id,
    required this.at,
    required this.category,
    required this.paidCash,
    required this.paidOnline,
    this.nonLiquidAmount, // Added
    this.note,
  });

  final String id;
  final DateTime at;
  final String category;

  /// Outflow paid from physical cash.
  final double paidCash;

  /// Outflow paid via UPI / card / bank.
  final double paidOnline;
  final double? nonLiquidAmount; // Added
  final String? note;

  /// Total expense (cash + online, or non-liquid if present).
  double get amount => nonLiquidAmount ?? (paidCash + paidOnline);

  Map<String, dynamic> toJson() => {
    'id': id,
    'at': at.toIso8601String(),
    'category': category,
    'amount': amount,
    'paidCash': paidCash,
    'paidOnline': paidOnline,
    'nonLiquidAmount': nonLiquidAmount, // Added
    'note': note,
  };

  static ExpenseRecord fromJson(Map<String, dynamic> j) {
    final legacyAmount = (j['amount'] as num).toDouble();
    final pc = (j['paidCash'] as num?)?.toDouble();
    final po = (j['paidOnline'] as num?)?.toDouble();
    final nl = (j['nonLiquidAmount'] as num?)?.toDouble(); // Added
    if (pc != null || po != null) {
      return ExpenseRecord(
        id: j['id'] as String,
        at: DateTime.parse(j['at'] as String),
        category: j['category'] as String,
        paidCash: pc ?? 0,
        paidOnline: po ?? 0,
        nonLiquidAmount: nl, // Added
        note: j['note'] as String?,
      );
    }
    return ExpenseRecord(
      id: j['id'] as String,
      at: DateTime.parse(j['at'] as String),
      category: j['category'] as String,
      paidCash: legacyAmount,
      paidOnline: 0,
      nonLiquidAmount: nl, // Added
      note: j['note'] as String?,
    );
  }
}

class ExchangeRecord {
  ExchangeRecord({
    required this.id,
    required this.at,
    required this.type, // 'Exchange' | 'Buy Old Device'
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    this.customerPhotoPath,
    this.idProofPhotoPath, // Added
    required this.workingStatusPlace,
    required this.idProofType, // 'Aadhar card' | 'Voter ID' | 'Driving Licence' | 'Passport'
    required this.idProofNumber,
    required this.deviceModel,
    required this.deviceColor,
    required this.imei1,
    required this.imei2,
    this.notes,
    required this.deviceImagePaths,
    required this.paidCash,
    required this.paidOnline,
    this.totalValue, // Added
  });

  final String id;
  final DateTime at;
  final String type;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String? customerPhotoPath;
  final String? idProofPhotoPath; // Added
  final String workingStatusPlace;
  final String idProofType;
  final String idProofNumber;
  final String deviceModel;
  final String deviceColor;
  final String imei1;
  final String imei2;
  final String? notes;
  final List<String> deviceImagePaths;
  final double paidCash;
  final double paidOnline;
  final double? totalValue; // Added

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'type': type,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,
        'customerPhotoPath': customerPhotoPath,
        'idProofPhotoPath': idProofPhotoPath, // Added
        'workingStatusPlace': workingStatusPlace,
        'idProofType': idProofType,
        'idProofNumber': idProofNumber,
        'deviceModel': deviceModel,
        'deviceColor': deviceColor,
        'imei1': imei1,
        'imei2': imei2,
        'notes': notes,
        'deviceImagePaths': deviceImagePaths,
        'paidCash': paidCash,
        'paidOnline': paidOnline,
        'totalValue': totalValue, // Added
      };

  factory ExchangeRecord.fromJson(Map<String, dynamic> j) {
    return ExchangeRecord(
      id: j['id'] as String,
      at: DateTime.parse(j['at'] as String),
      type: j['type'] as String,
      customerName: j['customerName'] as String? ?? '',
      customerPhone: j['customerPhone'] as String? ?? '',
      customerAddress: j['customerAddress'] as String? ?? '',
      customerPhotoPath: j['customerPhotoPath'] as String?,
      idProofPhotoPath: j['idProofPhotoPath'] as String?, // Added
      workingStatusPlace: j['workingStatusPlace'] as String? ?? '',
      idProofType: j['idProofType'] as String? ?? 'Aadhar card',
      idProofNumber: j['idProofNumber'] as String? ?? '',
      deviceModel: j['deviceModel'] as String? ?? '',
      deviceColor: j['deviceColor'] as String? ?? '',
      imei1: j['imei1'] as String? ?? '',
      imei2: j['imei2'] as String? ?? '',
      notes: j['notes'] as String?,
      deviceImagePaths: List<String>.from(j['deviceImagePaths'] as List<dynamic>? ?? []),
      paidCash: (j['paidCash'] as num?)?.toDouble() ?? 0.0,
      paidOnline: (j['paidOnline'] as num?)?.toDouble() ?? 0.0,
      totalValue: (j['totalValue'] as num?)?.toDouble(), // Added
    );
  }
}

class ShopSnapshot {
  ShopSnapshot({
    required this.sales,
    required this.expenses,
    this.drafts = const [],
    this.exchanges = const [],
    this.initialCashBalance = 0.0,
    this.initialOnlineBalance = 0.0,
  });

  final List<SaleRecord> sales;
  final List<ExpenseRecord> expenses;
  final List<BillDraft> drafts;
  final List<ExchangeRecord> exchanges;
  final double initialCashBalance;
  final double initialOnlineBalance;

  String encode() {
    return jsonEncode({
      'sales': sales.map((e) => e.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'drafts': drafts.map((e) => e.toJson()).toList(),
      'exchanges': exchanges.map((e) => e.toJson()).toList(),
      'initialCashBalance': initialCashBalance,
      'initialOnlineBalance': initialOnlineBalance,
    });
  }

  static ShopSnapshot decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return ShopSnapshot(sales: [], expenses: []);
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final sales = (map['sales'] as List<dynamic>? ?? [])
          .map((e) => SaleRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      final expenses = (map['expenses'] as List<dynamic>? ?? [])
          .map((e) => ExpenseRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      final drafts = (map['drafts'] as List<dynamic>? ?? [])
          .map((e) => BillDraft.fromJson(e as Map<String, dynamic>))
          .toList();
      final exchanges = (map['exchanges'] as List<dynamic>? ?? [])
          .map((e) => ExchangeRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      final initialCashBalance = (map['initialCashBalance'] as num?)?.toDouble() ?? 0.0;
      final initialOnlineBalance = (map['initialOnlineBalance'] as num?)?.toDouble() ?? 0.0;
      return ShopSnapshot(
        sales: sales,
        expenses: expenses,
        drafts: drafts,
        exchanges: exchanges,
        initialCashBalance: initialCashBalance,
        initialOnlineBalance: initialOnlineBalance,
      );
    } catch (_) {
      return ShopSnapshot(sales: [], expenses: []);
    }
  }
}


enum HistoryLineKind { sale, expense }

class HistoryLine {
  HistoryLine({
    required this.recordId,
    required this.at,
    required this.kind,
    required this.headline,
    required this.detail,
    required this.amount,
    required this.signedAmount,
    this.pendingAmount = 0,
    this.saleKind,
    this.customerName,
    this.supplierName,
    this.quantity,
  });

  /// [SaleRecord.id] or [ExpenseRecord.id] depending on [kind].
  final String recordId;
  final DateTime at;
  final HistoryLineKind kind;
  final String headline;
  final String detail;
  final double amount;
  final double signedAmount;

  /// Outstanding customer balance (partial payment). 0 means fully paid.
  final double pendingAmount;

  // Extra context for reports
  final SaleKind? saleKind;
  final String? customerName;
  final String? supplierName;
  final int? quantity;
}


class BillDraft {
  BillDraft({
    required this.id,
    required this.at,
    required this.type,
    required this.title,
    required this.dataJson,
  });

  final String id;
  final DateTime at;

  /// 'sales' | 'service'
  final String type;

  /// Display name for the draft (e.g. customer name or date).
  final String title;

  /// Raw JSON string of the form state.
  final String dataJson;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'type': type,
        'title': title,
        'dataJson': dataJson,
      };

  factory BillDraft.fromJson(Map<String, dynamic> j) {
    return BillDraft(
      id: j['id'] as String,
      at: DateTime.parse(j['at'] as String),
      type: j['type'] as String,
      title: j['title'] as String,
      dataJson: j['dataJson'] as String,
    );
  }
}

