import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/budget_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../widgets/budget_bar.dart';
import '../widgets/money_text.dart';

/// Each expense category with this month's spending and its monthly limit.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final budgets = AppScope.of(context).data.budgets;

    return StreamBuilder<List<BudgetStatus>>(
      stream: budgets.watchMonth(DateTime.now()),
      builder: (context, snap) {
        final list = snap.data ?? const <BudgetStatus>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l.budgetsHint, style: Theme.of(context).textTheme.bodySmall),
            ),
            for (final s in list) _BudgetCard(status: s),
          ],
        );
      },
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.status});

  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = categoryById(status.categoryId);

    String right;
    if (!status.hasLimit) {
      right = l.noLimit;
    } else if (status.leftCents >= 0) {
      right = l.leftAmount(formatCents(status.leftCents));
    } else {
      right = l.overAmount(formatCents(-status.leftCents));
    }

    return Card(
      key: Key('budget_${status.categoryId}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _editLimit(context, status),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: c.color.withValues(alpha: 0.18),
                    child: Icon(c.icon, color: c.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(c.label(l), style: theme.textTheme.titleMedium)),
                  Text(
                    right,
                    style: TextStyle(
                      color: status.hasLimit ? budgetColor(status.level) : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (status.hasLimit) ...[
                const SizedBox(height: 10),
                BudgetBar(status: status),
                const SizedBox(height: 6),
                Text(
                  l.spentOfLimit(formatCents(status.spentCents), formatCents(status.limitCents!)),
                  style: theme.textTheme.bodySmall,
                ),
              ] else if (status.spentCents > 0) ...[
                const SizedBox(height: 6),
                Text(formatCents(status.spentCents), style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _editLimit(BuildContext context, BudgetStatus status) async {
  final budgets = AppScope.of(context).data.budgets;
  final result = await showDialog<_LimitResult>(
    context: context,
    builder: (_) => _LimitDialog(status: status),
  );
  if (result == null) return;
  if (result.cents > 0) {
    await budgets.setLimit(status.categoryId, result.cents);
  } else {
    await budgets.removeLimit(status.categoryId);
  }
}

/// cents = 0 means "remove the limit".
class _LimitResult {
  const _LimitResult(this.cents);
  final int cents;
}

class _LimitDialog extends StatefulWidget {
  const _LimitDialog({required this.status});

  final BudgetStatus status;

  @override
  State<_LimitDialog> createState() => _LimitDialogState();
}

class _LimitDialogState extends State<_LimitDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.status.hasLimit ? centsToInput(widget.status.limitCents!) : '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = categoryById(widget.status.categoryId);
    return AlertDialog(
      title: Text('${l.setLimit}: ${c.label(l)}'),
      content: TextField(
        key: const Key('limitField'),
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: l.limitAmount, border: const OutlineInputBorder()),
      ),
      actions: [
        if (widget.status.hasLimit)
          TextButton(onPressed: () => Navigator.pop(context, const _LimitResult(0)), child: Text(l.removeLimit)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _LimitResult(parseCents(_controller.text.trim().replaceAll(',', '.'))),
          ),
          child: Text(l.save),
        ),
      ],
    );
  }
}
