import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/budget_repository.dart';
import '../data/database.dart';
import '../models/category.dart';
import '../widgets/budget_bar.dart';
import '../data/transaction_repository.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/money_text.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final repo = AppScope.of(context).repo;
    final now = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.balance, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                StreamBuilder<int>(
                  stream: repo.watchBalanceCents(),
                  builder: (context, snap) {
                    final cents = snap.data ?? 0;
                    return Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        formatCents(cents),
                        key: const Key('balanceText'),
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: cents < 0 ? AppColors.expense : null,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(l.thisMonth, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                StreamBuilder<MonthSummary>(
                  stream: repo.watchMonthSummary(now),
                  builder: (context, snap) {
                    final s = snap.data ?? const MonthSummary(incomeCents: 0, expenseCents: 0);
                    return Row(
                      children: [
                        Expanded(child: _Stat(label: l.income, cents: s.incomeCents, color: AppColors.income, icon: Icons.arrow_downward)),
                        const SizedBox(width: 12),
                        Expanded(child: _Stat(label: l.spending, cents: s.expenseCents, color: AppColors.expense, icon: Icons.arrow_upward)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        StreamBuilder<List<BudgetStatus>>(
          stream: AppScope.of(context).data.budgets.watchWarnings(now),
          builder: (context, snap) {
            final warnings = snap.data ?? const <BudgetStatus>[];
            if (warnings.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: _BudgetWarnings(warnings: warnings),
            );
          },
        ),
        const SizedBox(height: 24),
        Text(l.recentTransactions, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        StreamBuilder<List<Transaction>>(
          stream: repo.watchRecent(),
          builder: (context, snap) {
            final items = snap.data ?? const [];
            if (items.isEmpty) return EmptyState(icon: Icons.receipt_long, text: l.noTransactions);
            return Card(
              child: Column(
                children: [
                  for (final t in items)
                    TransactionTile(
                      transaction: t,
                      showDate: true,
                      onTap: () => showAddTransactionSheet(context, existing: t),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.cents, required this.color, required this.icon});

  final String label;
  final int cents;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          CircleAvatar(radius: 16, backgroundColor: color.withValues(alpha: 0.15), child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(formatCents(cents), style: TextStyle(fontWeight: FontWeight.w600, color: color)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetWarnings extends StatelessWidget {
  const _BudgetWarnings({required this.warnings});

  final List<BudgetStatus> warnings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      key: const Key('budgetWarnings'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(child: Text(l.budgetWarnings, style: theme.textTheme.titleMedium)),
              ],
            ),
            for (final w in warnings) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(categoryById(w.categoryId).label(l))),
                  Text(
                    w.level == BudgetLevel.over ? l.budgetOverLimit : l.budgetNearLimit,
                    style: TextStyle(color: budgetColor(w.level), fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              BudgetBar(status: w),
              const SizedBox(height: 4),
              Text(l.spentOfLimit(formatCents(w.spentCents), formatCents(w.limitCents!)), style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
