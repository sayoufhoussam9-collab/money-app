import 'package:drift/drift.dart';

import '../models/category.dart';
import 'database.dart';

/// Totals for one month, in cents.
class MonthSummary {
  const MonthSummary({required this.incomeCents, required this.expenseCents});
  final int incomeCents;
  final int expenseCents;
}

/// All reading and writing of transactions goes through here.
class TransactionRepository {
  TransactionRepository(this.db);

  final AppDatabase db;

  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
  static DateTime nextMonthStart(DateTime d) => DateTime(d.year, d.month + 1);

  Stream<List<Transaction>> watchMonth(DateTime month) {
    final q = db.select(db.transactions)
      ..where((t) => t.date.isBiggerOrEqualValue(monthStart(month)) & t.date.isSmallerThanValue(nextMonthStart(month)))
      ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)]);
    return q.watch();
  }

  Stream<List<Transaction>> watchRecent({int limit = 5}) {
    final q = db.select(db.transactions)
      ..orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.id)])
      ..limit(limit);
    return q.watch();
  }

  /// Income minus spending, over all time, in cents.
  Stream<int> watchBalanceCents() {
    return db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN type = 1 THEN amount_cents ELSE -amount_cents END), 0) AS balance '
          'FROM transactions',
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
        ));
  }

  Future<void> update(Transaction t) => db.update(db.transactions).replace(t.copyWith(note: Value(_clean(t.note))));

  Future<void> delete(int id) => (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();

  /// Puts back a transaction that was just deleted (for "Undo").
  Future<void> restore(Transaction t) => db.into(db.transactions).insert(t);

  static String? _clean(String? note) {
    final n = note?.trim();
    return (n == null || n.isEmpty) ? null : n;
  }
}
