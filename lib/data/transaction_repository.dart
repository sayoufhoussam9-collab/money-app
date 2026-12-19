import 'package:drift/drift.dart';

import '../models/category.dart';
import 'database.dart';

/// Totals for one month, in cents.
class MonthSummary {
  const MonthSummary({required this.incomeCents, required this.expenseCents});
  final int incomeCents;
  final int expenseCents;
}

/// Spending of one category in a period.
class CategoryTotal {
  const CategoryTotal(this.categoryId, this.cents);
  final String categoryId;
  final int cents;
}

/// Income and spending of one month.
class MonthTotals {
  const MonthTotals({required this.month, required this.incomeCents, required this.expenseCents});
  final DateTime month;
  final int incomeCents;
  final int expenseCents;
}

/// All reading and writing of transactions goes through here.
class TransactionRepository {
  TransactionRepository(this.db);

  final AppDatabase db;

  static int nowMs() => DateTime.now().millisecondsSinceEpoch;

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
  static DateTime nextMonthStart(DateTime d) => DateTime(d.year, d.month + 1);

  Stream<List<Transaction>> watchMonth(DateTime month) {
    final q = db.select(db.transactions)
      ..where((t) => t.deleted.equals(false) & t.date.isBiggerOrEqualValue(monthStart(month)) & t.date.isSmallerThanValue(nextMonthStart(month)))
      ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]);
    return q.watch();
  }

  Stream<List<Transaction>> watchRange(DateTime from, DateTime to) {
    final q = db.select(db.transactions)
      ..where((t) => t.deleted.equals(false) & t.date.isBiggerOrEqualValue(from) & t.date.isSmallerThanValue(to))
      ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]);
    return q.watch();
  }

  /// Income and spending for the last [count] months, oldest first, ending with [month].
  Stream<List<MonthTotals>> watchMonthlyTotals(DateTime month, {int count = 6}) {
    final first = DateTime(month.year, month.month - count + 1);
    return watchRange(first, nextMonthStart(month)).map((items) {
      return [
        for (var i = 0; i < count; i++)
          () {
            final m = DateTime(first.year, first.month + i);
            final s = summarize(items.where((t) => t.date.year == m.year && t.date.month == m.month).toList());
            return MonthTotals(month: m, incomeCents: s.incomeCents, expenseCents: s.expenseCents);
          }(),
      ];
    });
  }

  /// Spending per category, the biggest first.
  static List<CategoryTotal> spendingByCategory(List<Transaction> items) {
    final totals = <String, int>{};
    for (final t in items.where((t) => t.type == TransactionType.expense.index)) {
      totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amountCents;
    }
    final list = [for (final e in totals.entries) CategoryTotal(e.key, e.value)]
      ..sort((a, b) => b.cents.compareTo(a.cents));
    return list;
  }

  /// Every transaction, oldest first (for export).
  Future<List<Transaction>> all() => (db.select(db.transactions)
        ..where((t) => t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.date), (t) => OrderingTerm.asc(t.id)]))
      .get();

  Stream<List<Transaction>> watchRecent({int limit = 5}) {
    final q = db.select(db.transactions)
      ..where((t) => t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)])
      ..limit(limit);
    return q.watch();
  }

  /// Income minus spending, over all time, in cents.
  Stream<int> watchBalanceCents() {
    return db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN type = 1 THEN amount_cents ELSE -amount_cents END), 0) AS balance '
          'FROM transactions WHERE deleted = 0',
          readsFrom: {db.transactions},
        )
        .watchSingle()
        .map((row) => row.read<int>('balance'));
  }

  Stream<MonthSummary> watchMonthSummary(DateTime month) => watchMonth(month).map(summarize);

  static MonthSummary summarize(List<Transaction> items) {
    var income = 0, expense = 0;
    for (final t in items) {
      if (t.type == TransactionType.income.index) {
        income += t.amountCents;
      } else {
        expense += t.amountCents;
      }
    }
    return MonthSummary(incomeCents: income, expenseCents: expense);
  }

  Future<int> add({
    required TransactionType type,
    required int amountCents,
    required String categoryId,
    String? note,
    required DateTime date,
  }) {
    return db.into(db.transactions).insert(TransactionsCompanion.insert(
          type: type.index,
          amountCents: amountCents,
          categoryId: categoryId,
          note: Value(_clean(note)),
          date: date,
          updatedAt: Value(nowMs()),
        ));
  }

  Future<void> update(Transaction t) =>
      db.update(db.transactions).replace(t.copyWith(note: Value(_clean(t.note)), updatedAt: nowMs()));

  /// Hides the transaction. It is kept (marked deleted) so the delete reaches other devices.
  Future<void> delete(int id) => (db.update(db.transactions)..where((t) => t.id.equals(id)))
      .write(TransactionsCompanion(deleted: const Value(true), updatedAt: Value(nowMs())));

  /// Puts back a transaction that was just deleted (for "Undo").
  Future<void> restore(Transaction t) => (db.update(db.transactions)..where((x) => x.id.equals(t.id)))
      .write(TransactionsCompanion(deleted: const Value(false), updatedAt: Value(nowMs())));

  static String? _clean(String? note) {
    final n = note?.trim();
    return (n == null || n.isEmpty) ? null : n;
  }
}
