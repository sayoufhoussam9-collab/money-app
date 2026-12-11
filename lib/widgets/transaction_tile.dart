import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../theme.dart';
import 'money_text.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction, this.onTap, this.showDate = false});

  final Transaction transaction;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = categoryById(transaction.categoryId);
    final isIncome = transaction.type == TransactionType.income.index;
    final color = isIncome ? AppColors.income : AppColors.expense;
    final sign = isIncome ? '+' : '−';
    final note = transaction.note;
    final subtitle = [
      ?note,
      if (showDate) friendlyDate(context, transaction.date),
    ].join(' · ');

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: c.color.withValues(alpha: 0.18),
        child: Icon(c.icon, color: c.color),
      ),
      title: Text(c.label(l)),
      subtitle: subtitle.isEmpty ? null : Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Directionality(
        textDirection: TextDirection.ltr,
        child: Text(
          '$sign${formatCents(transaction.amountCents)}',
          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
    );
  }
}

/// "Today", "Yesterday", or a date like "Mon 8 Dec" in the app language.
String friendlyDate(BuildContext context, DateTime date) {
  final l = AppLocalizations.of(context);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(date.year, date.month, date.day);
  if (d == today) return l.today;
  if (d == today.subtract(const Duration(days: 1))) return l.yesterday;
  final locale = Localizations.localeOf(context).languageCode;
  final pattern = d.year == now.year ? 'EEE d MMM' : 'd MMM y';
  return DateFormat(pattern, locale).format(d);
}
