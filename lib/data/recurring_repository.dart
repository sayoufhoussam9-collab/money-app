import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import 'database.dart';

enum RepeatFrequency { weekly, monthly }

class RecurringRepository {
  RecurringRepository(this.db);

  final AppDatabase db;

  Stream<List<RecurringRule>> watchRules() =>
      (db.select(db.recurringRules)
            ..where((r) => r.deleted.equals(false))
            ..orderBy([(r) => OrderingTerm.asc(r.nextDate)]))
          .watch();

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
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ));
    await processDue(now: now);
  }

  /// Stops a rule (kept, marked deleted, so the stop reaches other devices).
  Future<void> deleteRule(int id) => (db.update(db.recurringRules)..where((r) => r.id.equals(id))).write(
      RecurringRulesCompanion(deleted: const Value(true), updatedAt: Value(DateTime.now().millisecondsSinceEpoch)));

  /// Id of the transaction a rule makes on a date. The same on every device,
  /// so two phones that both add a due item do not make a duplicate.
  static String occurrenceUid(String ruleUid, DateTime date) =>
      const Uuid().v5(Namespace.url.value, 'money-app:$ruleUid:${date.year}-${date.month}-${date.day}');

  /// Adds every repeating transaction that is due up to today.
  /// Safe to call many times: each date is added only once.
  /// Returns how many transactions were added.
  Future<int> processDue({DateTime? now}) {
    final today = now ?? DateTime.now();
    final endOfToday = DateTime(today.year, today.month, today.day + 1);
    return db.transaction(() async {
      var added = 0;
      final due = await (db.select(db.recurringRules)
            ..where((r) => r.deleted.equals(false) & r.nextDate.isSmallerThanValue(endOfToday)))
          .get();
      for (final rule in due) {
        var next = rule.nextDate;
        while (next.isBefore(endOfToday)) {
          final inserted = await db.into(db.transactions).insert(
                TransactionsCompanion.insert(
                  uid: Value(occurrenceUid(rule.uid, next)),
                  type: rule.type,
                  amountCents: rule.amountCents,
                  categoryId: rule.categoryId,
                  note: Value(rule.note),
                  date: next,
                  updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
                ),
                mode: InsertMode.insertOrIgnore, // already there (e.g. synced from another phone)
              );
          if (inserted > 0) added++;
          next = nextOccurrence(rule.startDate, next, RepeatFrequency.values[rule.frequency]);
        }
        await (db.update(db.recurringRules)..where((r) => r.id.equals(rule.id)))
            .write(RecurringRulesCompanion(nextDate: Value(next), updatedAt: Value(DateTime.now().millisecondsSinceEpoch)));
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
