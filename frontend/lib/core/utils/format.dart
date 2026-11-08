import 'package:intl/intl.dart';

/// Peso formatting everywhere (₱3,000), never a bare number.
String formatPeso(num? value) {
  if (value == null) return '₱0';
  return NumberFormat.currency(locale: 'en_PH', symbol: '₱', decimalDigits: value % 1 == 0 ? 0 : 2).format(value);
}

String formatDateShort(String? iso) {
  if (iso == null || iso.isEmpty) return 'Date TBA';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return DateFormat('MMM d, yyyy').format(d);
}
