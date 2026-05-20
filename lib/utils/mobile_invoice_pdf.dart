import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/shop_models.dart';

final _pdfInr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

String _pdfMoney(double v) => _pdfInr.format(v);

/// Share a simple tax invoice PDF (ASCII-friendly for default PDF fonts).
Future<void> shareMobileInvoicePdf({
  required List<MobileInvoiceLine> lines,
  required double subtotal,
  required double discount,
  required double gstRate,
  required double gstAmount,
  required double grandTotal,
  required double paidCash,
  required double paidOnline,
  required double paidEmi,
  double pendingAmount = 0,
  String? customerName,
  String? customerPhone,
  String? invoiceNo,
}) async {
  final bytes = await buildMobileInvoicePdfBytes(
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
  final stamp = DateTime.now().millisecondsSinceEpoch;
  await Printing.sharePdf(bytes: bytes, filename: 'invoice_$stamp.pdf');
}

Future<Uint8List> buildMobileInvoicePdfBytes({
  required List<MobileInvoiceLine> lines,
  required double subtotal,
  required double discount,
  required double gstRate,
  required double gstAmount,
  required double grandTotal,
  required double paidCash,
  required double paidOnline,
  required double paidEmi,
  double pendingAmount = 0,
  String? customerName,
  String? customerPhone,
  String? invoiceNo,
}) async {
  final doc = pw.Document();
  final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  const shopName = 'Sri Metro Mobiles';
  const shopGstin = '33DBCPR0025Q1ZK';
  const shopPhones = '9500700797, 9500700764';
  const shopAddress =
      '866, Near Arunachala Kovil, Gandhi Silai, RAJAPALAYAM - 626 117.';

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // HEADER - Blue Box
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xff2563eb),
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      shopName.toUpperCase(),
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'GSTIN: $shopGstin',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'Cell: $shopPhones',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.SizedBox(
                      width: 300,
                      child: pw.Text(
                        shopAddress,
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Tax invoice',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      dateStr,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.white,
                      ),
                    ),
                    if (invoiceNo != null && invoiceNo.isNotEmpty)
                      pw.Text(
                        'Ref: $invoiceNo',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.white,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // CUSTOMER SECTION
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xfff9fbff),
                    border: pw.Border.all(
                      color: const PdfColor.fromInt(0xffdbeafe),
                    ),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Customer',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        customerName?.isNotEmpty == true
                            ? customerName!.trim()
                            : '—',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (customerPhone?.isNotEmpty == true)
                        pw.Text(
                          customerPhone!.trim(),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xfff9fbff),
                    border: pw.Border.all(
                      color: const PdfColor.fromInt(0xffdbeafe),
                    ),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Invoice Summary',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Category: Mobile & accessories',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        'ID: ${invoiceNo ?? '—'}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // LINE ITEMS
          pw.Text(
            'Line Items',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Table(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(
                color: PdfColors.grey200,
                style: pw.BorderStyle.dashed,
              ),
            ),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FixedColumnWidth(40),
              2: const pw.FixedColumnWidth(80),
              3: const pw.FixedColumnWidth(80),
            },
            children: [
              // Header
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xfff1f5ff),
                ),
                children: [
                  _th('Description'),
                  _th('Qty', align: pw.Alignment.center),
                  _th('Rate', align: pw.Alignment.centerRight),
                  _th('Amount', align: pw.Alignment.centerRight),
                ],
              ),
              // Body
              for (final line in lines)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            line.productName,
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                          // Metadata Row
                          _itemMeta(line),
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        '${line.quantity}',
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        _pdfMoney(line.unitPrice),
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Text(
                        _pdfMoney(line.lineTotal),
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),

          // TOTALS & PAYMENT
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Payment Section
              pw.Expanded(
                flex: 1,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Payment',
                      style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: const PdfColor.fromInt(0xfff8fafc),
                        border: pw.Border.all(color: PdfColors.blueGrey100),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Column(
                        children: [
                          if (paidEmi > 0.005)
                            _pdfSummaryRow('EMI', _pdfMoney(paidEmi)),
                          if (paidCash > 0.005)
                            _pdfSummaryRow('Cash', _pdfMoney(paidCash),
                                color: const PdfColor.fromInt(0xff166534)),
                          if (paidOnline > 0.005)
                            _pdfSummaryRow('Online', _pdfMoney(paidOnline),
                                color: const PdfColor.fromInt(0xff0369a1)),
                          if (pendingAmount > 0.005) ...[
                            pw.Padding(
                              padding: const pw.EdgeInsets.symmetric(vertical: 4),
                              child: pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                            ),
                            _pdfSummaryRow('Pending Balance', _pdfMoney(pendingAmount),
                                color: const PdfColor.fromInt(0xffb45309), bold: true),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 40),
              // Totals Section
              pw.Expanded(
                flex: 1,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: const PdfColor.fromInt(0xfff8faff),
                    border: pw.Border.all(color: const PdfColor.fromInt(0xffbfdbfe)),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    children: [
                      _pdfSummaryRow('Subtotal', _pdfMoney(subtotal)),
                      _pdfSummaryRow('GST (${(gstRate * 100).toStringAsFixed(0)}%)',
                          _pdfMoney(gstAmount)),
                      if (discount > 0.005)
                        _pdfSummaryRow('Discount', '- ${_pdfMoney(discount)}',
                            color: PdfColors.red700),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 6),
                        child: pw.Divider(thickness: 1, color: const PdfColor.fromInt(0xffdbe7fb)),
                      ),
                      _pdfSummaryRow('Grand Total', _pdfMoney(grandTotal),
                          bold: true,
                          fontSize: 12,
                          color: const PdfColor.fromInt(0xff1e40af)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          pw.Spacer(),
          // FOOTER
          pw.Divider(thickness: 0.5, color: PdfColors.grey300),
          pw.SizedBox(height: 4),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Thank you for shopping with us.',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              ),
              pw.Text(
                'Generated from Mobile Shop App',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

pw.Widget _th(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(
      text,
      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
      textAlign: align == pw.Alignment.center
          ? pw.TextAlign.center
          : (align == pw.Alignment.centerRight
              ? pw.TextAlign.right
              : pw.TextAlign.left),
    ),
  );
}

pw.Widget _itemMeta(MobileInvoiceLine line) {
  final parts = <String>[
    if (line.brandName != null && line.brandName!.isNotEmpty) line.brandName!,
    if (line.color != null && line.color!.isNotEmpty) line.color!,
    if (line.phoneCondition == 'second_hand') 'Second-hand',
    if (line.imei1 != null && line.imei1!.isNotEmpty) 'IMEI 1: ${line.imei1}',
    if (line.imei2 != null && line.imei2!.isNotEmpty) 'IMEI 2: ${line.imei2}',
  ];
  if (parts.isEmpty) return pw.SizedBox();

  return pw.Padding(
    padding: const pw.EdgeInsets.only(top: 2),
    child: pw.Text(
      parts.join('  |  '),
      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
    ),
  );
}

pw.Widget _pdfSummaryRow(
  String label,
  String value, {
  bool bold = false,
  double fontSize = 9,
  PdfColor? color,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: fontSize,
            color: PdfColors.grey800,
          ),
        ),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: color ?? PdfColors.black,
          ),
        ),
      ],
    ),
  );
}

