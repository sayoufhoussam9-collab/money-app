import 'package:intl/intl.dart';

/// Formats an amount in US dollars, e.g. $1,250.00
String formatMoney(num amount, {String? locale}) =>
    NumberFormat.currency(locale: locale, symbol: r'$', decimalDigits: 2).format(amount);
