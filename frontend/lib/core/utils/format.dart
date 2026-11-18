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

/// A gig date the way the reference writes it: the weekday, then the day and
/// month — "Fri, Nov 20".
String formatDayLabel(String? iso) {
  if (iso == null || iso.isEmpty) return 'Date TBA';
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  return DateFormat('EEE, MMM d').format(d);
}

/// Initials for a name or a title — the first letter of the first two words,
/// so "Friday Night Acoustic Set" reads "FN" and "Star Label PH" reads "SL".
///
/// This is the rule the reference designs use for every avatar.
String initialsOf(String text) {
  final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.first[0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}
