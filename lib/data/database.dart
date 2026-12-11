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

@DriftDatabase(tables: [Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() => driftDatabase(name: 'money_app');
}
