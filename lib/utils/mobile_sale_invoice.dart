import '../models/shop_models.dart';
import 'money.dart';

/// Reconstructs invoice preview/PDF inputs from a persisted [SaleRecord].
class MobileSaleInvoiceData {
  const MobileSaleInvoiceData({
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.gstRate,
    required this.gstAmount,
    required this.grandTotal,
    required this.paidCash,
    required this.paidOnline,
    required this.paidEmi,
    this.customerName,
    this.customerPhone,
    this.invoiceNo,
  });

  final List<MobileInvoiceLine> lines;
  final double subtotal;
  final double discount;
  final double gstRate;
  final double gstAmount;
  final double grandTotal;
  final double paidCash;
  final double paidOnline;
  final double paidEmi;
  final String? customerName;
  final String? customerPhone;
  final String? invoiceNo;
}

List<MobileInvoiceLine> mobileInvoiceLinesForSale(SaleRecord sale) {
  final decoded = MobileInvoiceLine.decodeList(sale.invoiceLinesJson);
  if (decoded.isNotEmpty) return decoded;
  final q = sale.quantity;
  final up = sale.unitPrice;
  if (q != null && q > 0 && up != null && up > 0) {
    return [
      MobileInvoiceLine(
        productName: sale.title,
        quantity: q,
        unitPrice: up,
      ),
    ];
  }
  return [
    MobileInvoiceLine(
      productName: sale.title,
      quantity: 1,
      unitPrice: sale.total,
    ),
  ];
}

/// Returns data for [SaleKind.mobileAccessory] sales; otherwise `null`.
MobileSaleInvoiceData? buildMobileSaleInvoiceData(SaleRecord sale) {
  if (sale.kind != SaleKind.mobile && sale.kind != SaleKind.accessory) return null;
  final lines = mobileInvoiceLinesForSale(sale);
  final subtotal = lines.fold<double>(
    0,
    (a, b) => a + roundMoney(b.quantity * b.unitPrice),
  );
  final cn = sale.customerName?.trim();
  final cp = sale.customerPhone?.trim();
  return MobileSaleInvoiceData(
    lines: lines,
    subtotal: subtotal,
    discount: sale.discountAmount,
    gstRate: sale.gstRate,
    gstAmount: sale.gstAmount,
    grandTotal: sale.total,
    paidCash: sale.paidCash,
    paidOnline: sale.paidOnline,
    paidEmi: sale.paidEmi,
    customerName: (cn == null || cn.isEmpty) ? null : cn,
    customerPhone: (cp == null || cp.isEmpty) ? null : cp,
    invoiceNo: sale.id,
  );
}
