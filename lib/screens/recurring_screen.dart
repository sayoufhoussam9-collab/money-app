import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/database.dart';
import '../data/recurring_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/money_text.dart';

/// List of repeating items (rent, salary...). Each one can be stopped.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final recurring = AppScope.of(context).data.recurring;
    final locale = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(l.repeatingItems)),
      body: StreamBuilder<List<RecurringRule>>(
        stream: recurring.watchRules(),
        builder: (context, snap) {
          final rules = snap.data ?? const <RecurringRule>[];
          if (rules.isEmpty) return EmptyState(icon: Icons.repeat, text: l.repeatingEmpty);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final r in rules)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: _RuleTile(rule: r, locale: locale),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.rule, required this.locale});

  final RecurringRule rule;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = categoryById(rule.categoryId);
    final isIncome = rule.type == TransactionType.income.index;
    final freq = rule.frequency == RepeatFrequency.weekly.index ? l.everyWeek : l.everyMonth;
    final next = DateFormat('d MMM y', locale).format(rule.nextDate);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: c.color.withValues(alpha: 0.18),
        child: Icon(c.icon, color: c.color),
      ),
      title: Text(rule.note ?? c.label(l)),
      subtitle: Text('$freq · ${l.nextOn(next)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${isIncome ? '+' : '−'}${formatCents(rule.amountCents)}',
              style: TextStyle(color: isIncome ? AppColors.income : AppColors.expense, fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            key: Key('stopRule_${rule.id}'),
            tooltip: l.stopRepeating,
            icon: const Icon(Icons.stop_circle_outlined),
            onPressed: () => _confirmStop(context),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final recurring = AppScope.of(context).data.recurring;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.stopRepeatingConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(l.stopRepeating)),
        ],
      ),
    );
    if (ok == true) await recurring.deleteRule(rule.id);
  }
}
