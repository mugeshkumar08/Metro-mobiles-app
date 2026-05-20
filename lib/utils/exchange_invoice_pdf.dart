import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:tamil_pdf_shaper/tamil_pdf_shaper.dart';

import '../models/shop_models.dart';

final _pdfInr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

String _pdfMoney(double v) => _pdfInr.format(v);

/// Shares/Downloads the Exchange or Buyback PDF Invoice.
Future<void> shareExchangeInvoicePdf(ExchangeRecord record) async {
  final bytes = await buildExchangeInvoicePdfBytes(record);
  final stamp = record.at.millisecondsSinceEpoch;
  final filename = record.type == 'Exchange'
      ? 'exchange_receipt_$stamp.pdf'
      : 'buyback_receipt_$stamp.pdf';
  await Printing.sharePdf(bytes: bytes, filename: filename);
}

/// Builds the Exchange or Buyback PDF bytes.
Future<Uint8List> buildExchangeInvoicePdfBytes(ExchangeRecord record) async {
  final doc = pw.Document();
  final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(record.at);

  const shopName = 'Sri Metro Mobiles';
  const shopGstin = '33DBCPR0025Q1ZK';
  const shopPhones = '9500700797, 9500700764';
  const shopAddress =
      '866, Near Arunachala Kovil, Gandhi Silai, RAJAPALAYAM - 626 117.';

  // Load the bundled compatible Tamil font from tamil_pdf_shaper package
  final tamilFont = await TamilPdfFont.load();

  // Apply complex Unicode Tamil text shaping via the tamil_pdf_shaper engine
  final termsHeading = "நிபந்தனைகள் மற்றும் உடன்படிக்கை (Terms and Conditions):".toTamilPdf;
  final termLine1 = "1. மேலே குறிப்பிட்டுள்ள விபரங்கள் அனைத்தும் சரியானவை மற்றும் இதில் குறிப்பிட்டுள்ள Mobile Net Work மற்றும் Sim Number கள் நான் உபயோகித்தவை. இதனால் ஏதேனும் சட்டப்பிரச்சனைகள் ஏற்படும் பட்சத்தில் அதற்கு முழு பொறுப்பும் நானே ஏற்பேன்.".toTamilPdf;
  final noteLabel = "குறிப்பு: ".toTamilPdf;
  final noteContent = "விற்கப்பட்ட பழைய மொபைல்கள் திரும்ப வாங்கப்பட மாட்டாது.".toTamilPdf;

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          // HEADER - Blue Box (Matches Sales/Service invoices exactly)
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xff2563eb), // Same bright blue as sales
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
                      record.type == 'Exchange' ? 'Exchange Receipt' : 'Buyback Receipt',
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
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // TWO-COLUMN CUSTOMER & RECEIPT INFO
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Left: Customer details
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
                        'Customer Details',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        record.customerName.trim().isNotEmpty ? record.customerName : '—',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text('Phone: ${record.customerPhone}', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text('Address: ${record.customerAddress}', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text('Working Status/Place: ${record.workingStatusPlace}', style: const pw.TextStyle(fontSize: 9)),
                      pw.Text('ID Verification: ${record.idProofType} (${record.idProofNumber})', style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              // Right: Transaction Summary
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
                        'Transaction Summary',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Category: Old Device ${record.type}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        'Receipt No: EXCH-${record.id}',
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Date: $dateStr',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // RECEIVED DEVICE SPECIFICATION TABLE (Replaces line items with custom tabular format)
          pw.Text(
            'Received Device Description',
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
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(3),
            },
            children: [
              // Header
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xfff1f5ff),
                ),
                children: [
                  _th('Device Specification'),
                  _th('Description'),
                ],
              ),
              // Body Rows
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text('Device Model', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text(record.deviceModel, style: const pw.TextStyle(fontSize: 9)),
                  ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text('Device Color', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text(record.deviceColor, style: const pw.TextStyle(fontSize: 9)),
                  ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text('IMEI 1 Number', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text(record.imei1, style: const pw.TextStyle(fontSize: 9)),
                  ),
                ],
              ),
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text('IMEI 2 Number', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    child: pw.Text(record.imei2, style: const pw.TextStyle(fontSize: 9)),
                  ),
                ],
              ),
              if (record.notes != null && record.notes!.isNotEmpty)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: pw.Text('Observations', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      child: pw.Text(record.notes!, style: const pw.TextStyle(fontSize: 9)),
                    ),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 20),

          // TOTALS & PAYMENT DETAILS
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Settlement Payout split details
              pw.Expanded(
                flex: 1,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Settlement Payout',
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
                          if (record.type == 'Exchange') ...[
                            _pdfSummaryRow('Direct Trade-In Credit', 'Yes', color: const PdfColor.fromInt(0xff1e40af), bold: true),
                            _pdfSummaryRow('Liquid Outflow', 'Rs. 0.00', color: PdfColors.grey600),
                          ] else ...[
                            if (record.paidCash > 0.005)
                              _pdfSummaryRow('Paid by Cash', _pdfMoney(record.paidCash), color: const PdfColor.fromInt(0xff166534)),
                            if (record.paidOnline > 0.005)
                              _pdfSummaryRow('Paid by Online/Bank', _pdfMoney(record.paidOnline), color: const PdfColor.fromInt(0xff0369a1)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 40),
              // Right: Grand Total Valuation Box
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
                      _pdfSummaryRow('Assessed Buyback Value', _pdfMoney(record.totalValue ?? 0.0),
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

          // SIGNATURE BLOCK
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey400),
                  pw.SizedBox(height: 4),
                  pw.Text('Customer Signature / Thumb Impression', style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey400),
                  pw.SizedBox(height: 4),
                  pw.Text('Authorized Signature (Sri Metro Mobiles)', style: pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // TAMIL TERMS & CONDITIONS (NATIVE CRISP VECTOR TEXT - Renders perfectly shaped Indic characters)
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              color: PdfColors.grey50,
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  termsHeading,
                  style: pw.TextStyle(
                    font: tamilFont,
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  termLine1,
                  style: pw.TextStyle(
                    font: tamilFont,
                    fontSize: 8,
                    color: PdfColors.grey800,
                    lineSpacing: 2.0,
                  ),
                ),
                pw.SizedBox(height: 5),
                pw.RichText(
                  text: pw.TextSpan(
                    children: [
                      pw.TextSpan(
                        text: noteLabel,
                        style: pw.TextStyle(
                          font: tamilFont,
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red800,
                        ),
                      ),
                      pw.TextSpan(
                        text: noteContent,
                        style: pw.TextStyle(
                          font: tamilFont,
                          fontSize: 8,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
