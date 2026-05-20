import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/shop_models.dart';
import '../theme/app_theme.dart';
import '../utils/exchange_invoice_pdf.dart';
import '../utils/money.dart';
import 'premium_surface.dart';

/// Full-screen bottom sheet — premium exchange receipt preview.
Future<void> showPremiumExchangeInvoiceSheet(
  BuildContext context,
  ExchangeRecord record,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) {
          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.glassFill,
                  border: Border(
                    top: BorderSide(color: AppTheme.cardBorderLite, width: 1),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBorderLite,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                        children: [
                          _buildHeader(record),
                          const SizedBox(height: 20),
                          _buildCustomerBlock(context, record),
                          const SizedBox(height: 20),
                          _buildDeviceBlock(context, record),
                          const SizedBox(height: 20),
                          _buildFinancialBlock(context, record),
                          const SizedBox(height: 24),
                          _buildTamilTermsCard(context),
                          const SizedBox(height: 32),
                          _buildActionButtons(context, record),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _buildHeader(ExchangeRecord record) {
  final dt = DateFormat('dd MMM yyyy, hh:mm a').format(record.at);
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: [
              AppTheme.accent,
              AppTheme.accentDeep,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.swap_horiz_rounded,
          color: Colors.white,
          size: 26,
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SRI METRO MOBILES',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.accentDeep,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              record.type == 'Exchange'
                  ? 'Exchange Receipt'
                  : 'Buyback Receipt',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                color: AppTheme.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Receipt No: EXCH-${record.id} · $dt',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondaryLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

Widget _buildCustomerBlock(BuildContext context, ExchangeRecord record) {
  final t = Theme.of(context).textTheme;
  return PremiumSurface(
    padding: const EdgeInsets.all(18),
    radius: 18,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CUSTOMER DETAILS',
                style: t.labelSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  color: AppTheme.accentDeep,
                ),
              ),
              const SizedBox(height: 12),
              _InvoiceRow(label: 'Name', value: record.customerName),
              _InvoiceRow(label: 'Phone', value: record.customerPhone),
              _InvoiceRow(label: 'Address', value: record.customerAddress),
              _InvoiceRow(label: 'Working Place', value: record.workingStatusPlace),
              _InvoiceRow(
                label: 'Verification',
                value: '${record.idProofType} (${record.idProofNumber})',
              ),
            ],
          ),
        ),
        if (record.customerPhotoPath != null && !kIsWeb) ...[
          const SizedBox(width: 14),
          Column(
            children: [
              Container(
                width: 80,
                height: 100,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.cardBorderLite, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(
                    File(record.customerPhotoPath!),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Photo Uploaded',
                style: t.labelSmall?.copyWith(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.profit,
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

Widget _buildDeviceBlock(BuildContext context, ExchangeRecord record) {
  final t = Theme.of(context).textTheme;
  final thumbs = <Widget>[];

  if (!kIsWeb) {
    for (final path in record.deviceImagePaths) {
      thumbs.add(
        Container(
          width: 60,
          height: 60,
          margin: const EdgeInsets.only(right: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.cardBorderLite),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Image.file(File(path), fit: BoxFit.cover),
          ),
        ),
      );
    }
  }

  return PremiumSurface(
    padding: const EdgeInsets.all(18),
    radius: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RECEIVED DEVICE SPECIFICATIONS',
          style: t.labelSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
            color: AppTheme.accentDeep,
          ),
        ),
        const SizedBox(height: 12),
        _InvoiceRow(label: 'Model Name', value: record.deviceModel, bold: true),
        _InvoiceRow(label: 'Color', value: record.deviceColor),
        _InvoiceRow(label: 'IMEI 1', value: record.imei1),
        _InvoiceRow(label: 'IMEI 2', value: record.imei2),
        if (record.notes != null && record.notes!.isNotEmpty)
          _InvoiceRow(label: 'Observations', value: record.notes!),
        if (thumbs.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'DEVICE IMAGES',
            style: t.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 9,
              color: AppTheme.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: thumbs),
          ),
        ],
      ],
    ),
  );
}

Widget _buildFinancialBlock(BuildContext context, ExchangeRecord record) {
  final t = Theme.of(context).textTheme;
  final isExchange = record.type == 'Exchange';
  return PremiumSurface(
    padding: const EdgeInsets.all(18),
    radius: 18,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FINANCIAL VALUATION',
          style: t.labelSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
            color: isExchange ? AppTheme.accentDeep : AppTheme.expense,
          ),
        ),
        const SizedBox(height: 12),
        _InvoiceRow(
          label: 'Total Assessed Buyback Value',
          value: formatMoney(record.totalValue ?? 0.0),
          bold: true,
          accentColor: isExchange ? AppTheme.accentDeep : AppTheme.expense,
        ),
        if (!isExchange) ...[
          _InvoiceRow(label: 'Paid by Cash', value: formatMoney(record.paidCash)),
          _InvoiceRow(label: 'Paid by Bank/Online Transfer', value: formatMoney(record.paidOnline)),
        ] else ...[
          _InvoiceRow(
            label: 'Settlement Method',
            value: 'Direct Device Trade-In Credit (₹0 Liquid Payout)',
            bold: true,
            accentColor: AppTheme.accentDeep,
          ),
        ],
      ],
    ),
  );
}

Widget _buildTamilTermsCard(BuildContext context) {
  final t = Theme.of(context).textTheme;
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.expense.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.expense.withValues(alpha: 0.15)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'நிபந்தனைகள் மற்றும் உடன்படிக்கை (Terms & Conditions):',
          style: t.labelSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppTheme.expense,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '1. இந்த சாதனம் என்னுடைய சொந்த உடைமை என்றும், இதற்கு நான் முழு உரிமை உடையவர் என்றும் உறுதி அளிக்கிறேன். (I certify that this device is my own property.)',
          style: t.bodySmall?.copyWith(fontSize: 10, height: 1.35, color: AppTheme.textSecondaryLight),
        ),
        const SizedBox(height: 6),
        Text(
          '2. இந்த சாதனத்தில் எவ்வித சட்டவிரோத செயல்களும் செய்யப்படவில்லை என்றும், திருடப்பட்ட பொருள் அல்ல என்றும் உறுதியளிக்கிறேன். (I certify that this device is not a stolen item.)',
          style: t.bodySmall?.copyWith(fontSize: 10, height: 1.35, color: AppTheme.textSecondaryLight),
        ),
        const SizedBox(height: 6),
        Text(
          '3. இதில் கூறப்பட்டுள்ள விபரங்கள் அனைத்தும் உண்மை என்று சான்றளிக்கிறேன். (I certify that all details provided herein are true.)',
          style: t.bodySmall?.copyWith(fontSize: 10, height: 1.35, color: AppTheme.textSecondaryLight),
        ),
      ],
    ),
  );
}

Widget _buildActionButtons(BuildContext context, ExchangeRecord record) {
  return Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text('Close'),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: FilledButton.icon(
          onPressed: () async {
            await shareExchangeInvoicePdf(record);
          },
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.accentDeep,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Download PDF'),
        ),
      ),
    ],
  );
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.accentColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondaryLight,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                color: accentColor ?? AppTheme.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
