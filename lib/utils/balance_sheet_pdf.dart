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

/// Shares the detailed balance sheet PDF over native sheet.
Future<void> shareBalanceSheetPdf(List<HistoryLine> items) async {
  final bytes = await buildBalanceSheetPdfBytes(items);
  final stamp = DateTime.now().millisecondsSinceEpoch;
  await Printing.sharePdf(
    bytes: bytes,
    filename: 'detailed_balance_sheet_$stamp.pdf',
  );
}

/// Builds the A4 multi-page balance sheet PDF document bytes.
Future<Uint8List> buildBalanceSheetPdfBytes(List<HistoryLine> items) async {
  final doc = pw.Document();
  final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  const shopName = 'Sri Metro Mobiles';
  const shopGstin = '33DBCPR0025Q1ZK';
  const shopPhones = '9500700797, 9500700764';
  const shopAddress =
      '866, Near Arunachala Kovil, Gandhi Silai, RAJAPALAYAM - 626 117.';

  double totalMobile = 0;
  double totalAccessory = 0;
  double totalService = 0;
  double totalExp = 0;

  for (final h in items) {
    if (h.kind == HistoryLineKind.sale) {
      if (h.saleKind == SaleKind.service) {
        totalService += h.amount;
      } else if (h.saleKind == SaleKind.accessory) {
        totalAccessory += h.amount;
      } else {
        totalMobile += h.amount;
      }
    } else {
      totalExp += h.amount;
    }
  }

  final netProfit = totalMobile + totalAccessory + totalService - totalExp;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        // HEADER - Blue Box (Consistent with our invoice layouts)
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
                    'DETAILED BALANCE SHEET',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Printed: $dateStr',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    'Period: Today',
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

        // STATS BAR CARD
        pw.Container(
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
                'Financial Performance Summary',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _summaryCell('Mobile Sales', _pdfMoney(totalMobile), const PdfColor.fromInt(0xff1e40af)),
                  _summaryCell('Accessory Sales', _pdfMoney(totalAccessory), const PdfColor.fromInt(0xff6b21a8)),
                  _summaryCell('Service Sales', _pdfMoney(totalService), const PdfColor.fromInt(0xff15803d)),
                  _summaryCell('Expenses', _pdfMoney(totalExp), const PdfColor.fromInt(0xffb91c1c)),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(height: 0.5, color: PdfColors.grey300),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Net Profit (Sales + Service - Expenses)',
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                  ),
                  pw.Text(
                    _pdfMoney(netProfit),
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: netProfit >= 0 ? const PdfColor.fromInt(0xff15803d) : const PdfColor.fromInt(0xffb91c1c),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 20),

        // TRANSACTIONS TABLE TITLE
        pw.Text(
          'Transaction Ledger Lines (${items.length} lines)',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
        ),
        pw.SizedBox(height: 6),

        // TRANSACTIONS TABLE
        pw.Table(
          border: const pw.TableBorder(
            horizontalInside: pw.BorderSide(
              color: PdfColors.grey200,
              style: pw.BorderStyle.dashed,
            ),
          ),
          columnWidths: const {
            0: pw.FixedColumnWidth(80),
            1: pw.FixedColumnWidth(50),
            2: pw.FlexColumnWidth(3),
            3: pw.FlexColumnWidth(2),
            4: pw.FixedColumnWidth(65),
            5: pw.FixedColumnWidth(55),
            6: pw.FixedColumnWidth(65),
            7: pw.FixedColumnWidth(65),
          },
          children: [
            // Header Row
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xfff1f5ff),
              ),
              children: [
                _th('DATE', align: pw.Alignment.centerLeft),
                _th('KIND', align: pw.Alignment.center),
                _th('DETAIL', align: pw.Alignment.centerLeft),
                _th('PARTY', align: pw.Alignment.centerLeft),
                _th('MOBILE', align: pw.Alignment.centerRight),
                _th('ACCY', align: pw.Alignment.centerRight),
                _th('SERVICE', align: pw.Alignment.centerRight),
                _th('EXPENSES', align: pw.Alignment.centerRight),
              ],
            ),
            // Data Rows
            for (final h in items) _buildRow(h),
          ],
        ),
      ],
    ),
  );

  return doc.save();
}

pw.Widget _summaryCell(String label, String value, PdfColor color) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      pw.SizedBox(height: 2),
      pw.Text(value, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: color)),
    ],
  );
}

pw.Widget _th(String text, {pw.Alignment align = pw.Alignment.centerLeft}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(
      text,
      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
      textAlign: align == pw.Alignment.center
          ? pw.TextAlign.center
          : (align == pw.Alignment.centerRight
              ? pw.TextAlign.right
              : pw.TextAlign.left),
    ),
  );
}

pw.TableRow _buildRow(HistoryLine h) {
  final date = DateFormat('dd MMM yyyy').format(h.at);
  final time = DateFormat('hh:mm a').format(h.at);

  String kindLabel = h.kind == HistoryLineKind.expense ? 'EXPENSE' : 'SALE';
  if (h.kind == HistoryLineKind.sale) {
    if (h.saleKind == SaleKind.service) {
      kindLabel = 'SERVICE';
    } else if (h.saleKind == SaleKind.accessory) {
      kindLabel = 'ACCY';
    } else {
      kindLabel = 'MOBILE';
    }
  }

  final party = h.kind == HistoryLineKind.sale ? (h.customerName ?? '—') : 'Shop';

  final mobileText = h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.mobile ? _pdfMoney(h.amount) : '·';
  final accText = h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.accessory ? _pdfMoney(h.amount) : '·';
  final serviceText = h.kind == HistoryLineKind.sale && h.saleKind == SaleKind.service ? _pdfMoney(h.amount) : '·';
  final expText = h.kind == HistoryLineKind.expense ? _pdfMoney(h.amount) : '·';

  return pw.TableRow(
    children: [
      // Date & Time
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(date, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
            pw.Text(time, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          ],
        ),
      ),
      // Kind
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          kindLabel,
          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          textAlign: pw.TextAlign.center,
        ),
      ),
      // Detail
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(h.headline, style: const pw.TextStyle(fontSize: 8)),
      ),
      // Party
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(party, style: const pw.TextStyle(fontSize: 8)),
      ),
      // Mobile
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          mobileText,
          style: pw.TextStyle(fontSize: 8, fontWeight: mobileText != '·' ? pw.FontWeight.bold : pw.FontWeight.normal),
          textAlign: pw.TextAlign.right,
        ),
      ),
      // Accy
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          accText,
          style: pw.TextStyle(fontSize: 8, fontWeight: accText != '·' ? pw.FontWeight.bold : pw.FontWeight.normal),
          textAlign: pw.TextAlign.right,
        ),
      ),
      // Service
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          serviceText,
          style: pw.TextStyle(fontSize: 8, fontWeight: serviceText != '·' ? pw.FontWeight.bold : pw.FontWeight.normal),
          textAlign: pw.TextAlign.right,
        ),
      ),
      // Expenses
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(
          expText,
          style: pw.TextStyle(fontSize: 8, fontWeight: expText != '·' ? pw.FontWeight.bold : pw.FontWeight.normal),
          textAlign: pw.TextAlign.right,
        ),
      ),
    ],
  );
}
