import 'package:drift/drift.dart';

import '../models/category.dart';
import 'database.dart';
import 'transaction_repository.dart';

enum BudgetLevel { ok, warning, over }

/// One category this month: what was spent and its limit (if any).
class BudgetStatus {
  const BudgetStatus({required this.categoryId, required this.spentCents, this.limitCents});

  final String categoryId;
  final int spentCents;
  final int? limitCents;

  bool get hasLimit => limitCents != null && limitCents! > 0;

  /// 0.0 = nothing spent, 1.0 = limit reached. 0 when there is no limit.
  double get ratio => hasLimit ? spentCents / limitCents! : 0;

  /// Warning from 80%, over from 100%.
  BudgetLevel get level => !hasLimit
      ? BudgetLevel.ok
      : ratio >= 1
          ? BudgetLevel.over
          : ratio >= 0.8
              ? BudgetLevel.warning
              : BudgetLevel.ok;

  int get leftCents => hasLimit ? limitCents! - spentCents : 0;
}

class BudgetRepository {
  BudgetRepository(this.db);

  final AppDatabase db;

  /// Every expense category with this month's spending and its limit.
  /// Categories with a limit come first.
  Stream<List<BudgetStatus>> watchMonth(DateTime month) {
    final from = TransactionRepository.monthStart(month);
    final to = TransactionRepository.nextMonthStart(month);
    return db
        .customSelect(
          'SELECT category_id, SUM(amount_cents) AS spent FROM transactions '
          'WHERE deleted = 0 AND type = ? AND date >= ? AND date < ? GROUP BY category_id',
          variables: [
            Variable.withInt(TransactionType.expense.index),
            Variable.withDateTime(from),
            Variable.withDateTime(to),
          ],
          readsFrom: {db.transactions, db.budgets},
        )
        .watch()
        .asyncMap((rows) async {
      final spent = {for (final r in rows) r.read<String>('category_id'): r.read<int>('spent')};
      final limits = {
        for (final b in await (db.select(db.budgets)..where((b) => b.deleted.equals(false))).get()) b.categoryId: b.limitCents,
      };
      final list = [
        for (final c in allCategories.where((c) => c.type == TransactionType.expense && (!c.hidden || limits.containsKey(c.id))))
          BudgetStatus(categoryId: c.id, spentCents: spent[c.id] ?? 0, limitCents: limits[c.id]),
      ];
      // Keep the category order, but put the ones with a limit first.
      final withLimit = list.where((s) => s.hasLimit).toList();
      final without = list.where((s) => !s.hasLimit).toList();
      return [...withLimit, ...without];
    });
  }

  /// Only the categories at 80% or more of their limit, the worst first.
  Stream<List<BudgetStatus>> watchWarnings(DateTime month) => watchMonth(month).map((list) {
        final w = list.where((s) => s.level != BudgetLevel.ok).toList()..sort((a, b) => b.ratio.compareTo(a.ratio));
        return w;
      });

  Future<void> setLimit(String categoryId, int limitCents) => db.into(db.budgets).insertOnConflictUpdate(
        BudgetsCompanion.insert(
          categoryId: categoryId,
          limitCents: limitCents,
          deleted: const Value(false),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );

  /// Marks the limit removed (kept so the removal syncs).
  Future<void> removeLimit(String categoryId) => (db.update(db.budgets)..where((b) => b.categoryId.equals(categoryId)))
      .write(BudgetsCompanion(deleted: const Value(true), updatedAt: Value(DateTime.now().millisecondsSinceEpoch)));
}
