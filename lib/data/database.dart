import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// 0 = expense, 1 = income (same order as TransactionType).
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => integer()();

  /// Amount in cents, always positive. $12.50 is stored as 1250.
  IntColumn get amountCents => integer()();
  TextColumn get categoryId => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// A monthly spending limit for one category.
class Budgets extends Table {
  TextColumn get categoryId => text()();
  IntColumn get limitCents => integer()();

  @override
  Set<Column> get primaryKey => {categoryId};
}

/// A transaction that repeats, like rent or salary.
/// frequency: 0 = weekly, 1 = monthly.
class RecurringRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get type => integer()();
  IntColumn get amountCents => integer()();
  TextColumn get categoryId => text()();
  TextColumn get note => text().nullable()();
  IntColumn get frequency => integer()();

  /// The first date. For monthly rules its day (e.g. the 31st) is kept,
  /// and shorter months use their last day.
  DateTimeColumn get startDate => dateTime()();

  /// The next date the app will add a transaction for this rule.
  DateTimeColumn get nextDate => dateTime()();
}

@DriftDatabase(tables: [Transactions, Budgets, RecurringRules])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(budgets);
            await m.createTable(recurringRules);
          }
        },
      );

  static QueryExecutor _openConnection() => driftDatabase(name: 'money_app');
}
