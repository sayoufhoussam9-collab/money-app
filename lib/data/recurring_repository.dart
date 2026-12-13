import 'package:drift/drift.dart';

import '../models/category.dart';
import 'database.dart';

enum RepeatFrequency { weekly, monthly }

class RecurringRepository {
  RecurringRepository(this.db);

  final AppDatabase db;

  Stream<List<RecurringRule>> watchRules() =>
      (db.select(db.recurringRules)..orderBy([(r) => OrderingTerm.asc(r.nextDate)])).watch();

  /// Creates a repeating item. The first transaction is on [start];
  /// if that is today or earlier it is added right away.
  Future<void> addRule({
    required TransactionType type,
    required int amountCents,
    required String categoryId,
    String? note,
    required RepeatFrequency frequency,
    required DateTime start,
    DateTime? now,
  }) async {
    final n = note?.trim();
    await db.into(db.recurringRules).insert(RecurringRulesCompanion.insert(
          type: type.index,
          amountCents: amountCents,
          categoryId: categoryId,
          note: Value((n == null || n.isEmpty) ? null : n),
          frequency: frequency.index,
          startDate: start,
          nextDate: start,
        ));
    await processDue(now: now);
  }

  Future<void> deleteRule(int id) => (db.delete(db.recurringRules)..where((r) => r.id.equals(id))).go();

  /// Adds every repeating transaction that is due up to today.
  /// Safe to call many times: each date is added only once.
  /// Returns how many transactions were added.
  Future<int> processDue({DateTime? now}) {
    final today = now ?? DateTime.now();
    final endOfToday = DateTime(today.year, today.month, today.day + 1);
    return db.transaction(() async {
      var added = 0;
      final due = await (db.select(db.recurringRules)..where((r) => r.nextDate.isSmallerThanValue(endOfToday))).get();
      for (final rule in due) {
        var next = rule.nextDate;
        while (next.isBefore(endOfToday)) {
          await db.into(db.transactions).insert(TransactionsCompanion.insert(
                type: rule.type,
                amountCents: rule.amountCents,
                categoryId: rule.categoryId,
                note: Value(rule.note),
                date: next,
              ));
          added++;
          next = nextOccurrence(rule.startDate, next, RepeatFrequency.values[rule.frequency]);
        }
        await (db.update(db.recurringRules)..where((r) => r.id.equals(rule.id)))
            .write(RecurringRulesCompanion(nextDate: Value(next)));
      }
      return added;
    });
  }

  /// The date after [current]. Monthly keeps the start day (31st -> 30th/28th in short months).
  static DateTime nextOccurrence(DateTime start, DateTime current, RepeatFrequency frequency) {
    switch (frequency) {
      case RepeatFrequency.weekly:
        return DateTime(current.year, current.month, current.day + 7, current.hour, current.minute);
      case RepeatFrequency.monthly:
        final year = current.year + (current.month == 12 ? 1 : 0);
        final month = current.month == 12 ? 1 : current.month + 1;
        final lastDay = DateTime(year, month + 1, 0).day;
        final day = start.day > lastDay ? lastDay : start.day;
        return DateTime(year, month, day, current.hour, current.minute);
    }
  }
}
