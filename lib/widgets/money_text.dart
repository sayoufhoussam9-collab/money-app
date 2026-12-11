import 'package:intl/intl.dart';

final _format = NumberFormat.currency(locale: 'en_US', symbol: r'$', decimalDigits: 2);

/// Formats an amount in US dollars, e.g. $1,250.00
String formatMoney(num amount) => _format.format(amount);

/// Same, from cents: 125000 -> $1,250.00
String formatCents(int cents) => formatMoney(cents / 100);

/// Parses what the user typed ("12.5") into cents (1250). Returns 0 if empty.
int parseCents(String text) {
  final value = double.tryParse(text) ?? 0;
  return (value * 100).round();
}

/// Turns cents back into the text the number pad shows: 1250 -> "12.5", 1200 -> "12".
String centsToInput(int cents) {
  final whole = cents ~/ 100;
  final rest = cents % 100;
  if (rest == 0) return '$whole';
  if (rest % 10 == 0) return '$whole.${rest ~/ 10}';
  return '$whole.${rest.toString().padLeft(2, '0')}';
}
