import 'package:intl/intl.dart';

final NumberFormat inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String formatMoney(double v) => inr.format(v);

/// Round to paise for GST / invoice math.
double roundMoney(double v) => (v * 100).round() / 100;

/// Whether two rupee amounts match when rounded to paise (avoids double drift / boundary issues).
bool sameMoney(double a, double b) =>
    (roundMoney(a) * 100).round() == (roundMoney(b) * 100).round();

/// Whole paise (integer); use when summing split payments to avoid double + drift.
int rupeesToPaise(double rupees) => (roundMoney(rupees) * 100).round();

/// Parses user-entered amounts: strips ₹, spaces, and thousands commas (e.g. pasted "10,418.82").
double parseMoneyInput(String? raw) {
  if (raw == null) return 0;
  final cleaned = raw
      .trim()
      .replaceAll(RegExp(r'[₹\u20B9\s]'), '')
      .replaceAll(',', '');
  if (cleaned.isEmpty) return 0;
  return double.tryParse(cleaned) ?? 0;
}

/// True when [a] + [b] equals [total] with paise-accurate arithmetic (Initial+EMI vs bill, cash+online vs upfront).
bool partSumMatchesTotal(double a, double b, double total) =>
    rupeesToPaise(a) + rupeesToPaise(b) == rupeesToPaise(total);
