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

/// Initials for a title that is not a person's name — the first letter of
/// the first two words, so "Friday Night Acoustic Set" reads "FN".
///
/// (A person's name uses the first and last word instead, which is what
/// [UserAvatar] does by default.)
String titleInitials(String title) {
  final words = title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.first[0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}
