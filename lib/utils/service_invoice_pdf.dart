import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

final _pdfInr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

String _pdfMoney(double v) => _pdfInr.format(v);

Future<void> shareServiceInvoicePdf({
  required String description,
  required double totalAmount,
  required double paidCash,
  required double paidOnline,
  String? customerName,
  String? customerPhone,
  String? customerAddress,
}) async {
  final bytes = await buildServiceInvoicePdfBytes(
    description: description,
    totalAmount: totalAmount,
    paidCash: paidCash,
    paidOnline: paidOnline,
    customerName: customerName,
    customerPhone: customerPhone,
    customerAddress: customerAddress,
  );
  final stamp = DateTime.now().millisecondsSinceEpoch;
  await Printing.sharePdf(bytes: bytes, filename: 'service_bill_$stamp.pdf');
}

Future<Uint8List> buildServiceInvoicePdfBytes({
  required String description,
  required double totalAmount,
  required double paidCash,
  required double paidOnline,
  String? customerName,
  String? customerPhone,
  String? customerAddress,
}) async {
  final doc = pw.Document();
  final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  const shopName = 'Sri Metro Mobiles';
  const shopGstin = '33DBCPR0025Q1ZK';
  const shopPhones = '9500700797, 9500700764';
  const shopAddress =
      '866, Near Arunachala Kovil, Gandhi Silai, RAJAPALAYAM - 626 117.';

  final tamilFont = await PdfGoogleFonts.notoSansTamilRegular();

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
                      'Service Receipt',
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
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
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
                      if (customerAddress?.isNotEmpty == true) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          customerAddress!.trim(),
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey800,
                          ),
                        ),
                      ],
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
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Service Summary',
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Date: ${dateStr.split(",").first}',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                      pw.Text(
                        'Status: Received',
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // SERVICE DETAILS
          pw.Text(
            'Service Details',
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Text(
              description.isNotEmpty ? description : 'Service / other',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 24),

          // FINANCIAL SUMMARY
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xfff8faff),
              border: pw.Border.all(color: const PdfColor.fromInt(0xffbfdbfe)),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
            ),
            child: pw.Column(
              children: [
                _buildSummaryRow('Total Amount', _pdfMoney(totalAmount)),
                pw.SizedBox(height: 4),
                _buildSummaryRow('Cash Paid', _pdfMoney(paidCash)),
                pw.SizedBox(height: 4),
                _buildSummaryRow('Online Paid', _pdfMoney(paidOnline)),
                pw.Divider(color: const PdfColor.fromInt(0xffdbe7fb)),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Remaining Balance',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xff0f3bb8),
                      ),
                    ),
                    pw.Text(
                      _pdfMoney(totalAmount - (paidCash + paidOnline)),
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: const PdfColor.fromInt(0xff0f3bb8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.Spacer(),
          pw.Divider(color: PdfColors.grey300),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Thank you for choosing us for service.',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
              pw.Text('Generated from Mobile Shop App',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
            ],
          ),
        ],
      ),
    ),
  );

  // PAGE 2 - Terms and Conditions
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(
            'Terms & Conditions',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 8),
          pw.Divider(),
          pw.SizedBox(height: 12),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildTermItem(
                        '1. Please bring this receipt when you came to collect the equipment.'),
                    _buildTermItem(
                        '2. We are not responsible for the delay due to the non availability of spares.'),
                    _buildTermItem(
                        '3. We are not responsible for any complaint if the set is not collected within one month on the Date receipt.'),
                    _buildTermItem(
                        '4. We are not responsible for any damage due to the abnormal reasons at the time of repairing and the change in the model number during upgration.'),
                    _buildTermItem(
                        '5. We cannot give guarantee for any electronic components replace.'),
                    _buildTermItem(
                        '6. Extra amount will be charged for any additional repairs / services rendered other than those specified above.'),
                    _buildTermItem('7. Please check the equipment before delivery'),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildTermItem(
                      '1. பொருள் வாங்க வரும் பொழுது கண்டிப்பாக இந்த ரசீதை கொண்டு வரவும்.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '2. உதிரிப் பாகங்கள் கிடைக்காததால் ஏற்படும் தாமதத்திற்கு நாங்கள் பொறுப்பல்ல.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '3. பொருளை பில் தேதியிலிருந்து 1 மாதத்திற்குள் பெறாவிட்டால் கம்பெனி பொறுப்பல்ல.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '4. பழுது நீக்கும்பொழுது ஏற்படும் இழப்பிற்கு நாங்கள் பொறுப்பல்ல.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '5. நாங்கள் மாற்றித் தரும் எலக்ட்ரானிக் உதிரி பாகங்களுக்கு உத்திரவாதம் கிடையாது.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '6. மேலே குறிப்பிட்டதை தவிர ஏற்படும் வேலைகளுக்கு கூடுதலான சர்வீஸ் சார்ஜ் மற்றும் உதிரி பாகங்களுக்கு உண்டான விலை சேர்க்கப்படும்.',
                      font: tamilFont,
                    ),
                    _buildTermItem(
                      '7. பொருள்களை பெற்றுக்கொள்ளும் பொழுது சரிபார்த்து பெற்றுக் கொள்ளவும்',
                      font: tamilFont,
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 40),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Received Customer Sign : ..............................................',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text('Date : .....................................',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

pw.Widget _buildSummaryRow(String label, String value) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.Text(value, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
    ],
  );
}

pw.Widget _buildTermItem(String text, {pw.Font? font}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontSize: 8,
        lineSpacing: 1.5,
        font: font,
        color: const PdfColor.fromInt(0xff334155),
      ),
    ),
  );
}

