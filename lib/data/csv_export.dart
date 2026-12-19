import 'dart:io';

import 'package:intl/intl.dart' show DateFormat;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../models/category.dart';
import 'database.dart';

/// Builds a CSV text: Date, Type, Category, Amount (USD), Note.
/// Starts with a BOM so Excel shows Arabic correctly.
String buildCsv(List<Transaction> items, AppLocalizations l) {
  String cell(String v) {
    final needsQuotes = v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r');
    final escaped = v.replaceAll('"', '""');
    return needsQuotes ? '"$escaped"' : escaped;
  }

  final date = DateFormat('yyyy-MM-dd');
  final rows = <String>[
    [l.date, '${l.expense} / ${l.income}', l.category, '${l.amount} (USD)', l.note].map(cell).join(','),
    for (final t in items)
      [
        date.format(t.date),
        t.type == TransactionType.income.index ? l.income : l.expense,
        categoryById(t.categoryId).label(l),
        // Spending is negative, so a SUM in Excel gives the balance.
        ((t.type == TransactionType.income.index ? 1 : -1) * t.amountCents / 100).toStringAsFixed(2),
        t.note ?? '',
      ].map(cell).join(','),
  ];
  return '\uFEFF${rows.join('\r\n')}\r\n';
}

/// Writes the CSV to a file and opens the share menu (save to Files, send by WhatsApp or email...).
Future<void> shareCsv(List<Transaction> items, AppLocalizations l) async {
  final dir = await getTemporaryDirectory();
  final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final file = File('${dir.path}/money-$stamp.csv');
  await file.writeAsString(buildCsv(items, l));
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'text/csv')], subject: 'money-$stamp.csv'));
}
