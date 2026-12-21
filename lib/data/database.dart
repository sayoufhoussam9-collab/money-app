import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'database.g.dart';

/// Columns every synced table has.
/// updatedAt is milliseconds since 1970 of the last change on any device.
/// deleted = true hides the row but keeps it so the delete can sync.
mixin SyncColumns on Table {
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
}

/// A new random id for a row that syncs.
String newUid() => const Uuid().v4();

/// 0 = expense, 1 = income (same order as TransactionType).
class Transactions extends Table with SyncColumns {
  IntColumn get id => integer().autoIncrement()();

  /// Id shared by all devices (local [id] is only for this phone).
  TextColumn get uid => text().clientDefault(newUid)();
  IntColumn get type => integer()();

  /// Amount in cents, always positive. $12.50 is stored as 1250.
  IntColumn get amountCents => integer()();
  TextColumn get categoryId => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// A monthly spending limit for one category.
class Budgets extends Table with SyncColumns {
  TextColumn get categoryId => text()();
  IntColumn get limitCents => integer()();

  @override
  Set<Column> get primaryKey => {categoryId};
}

/// A transaction that repeats, like rent or salary.
/// frequency: 0 = weekly, 1 = monthly.
class RecurringRules extends Table with SyncColumns {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uid => text().clientDefault(newUid)();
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

/// Changes to categories: your own new ones, and edits of the ready ones.
/// [id] is the ready category's id (like 'food') or a new uid for your own.
/// For a ready category, a null name/icon/color means "keep the ready one".
/// deleted = true hides the category from the lists; old items still show it.
@DataClassName('CategoryRow')
class Categories extends Table with SyncColumns {
  TextColumn get id => text()();
  IntColumn get type => integer()();
  TextColumn get name => text().nullable()();
  TextColumn get iconKey => text().nullable()();
  IntColumn get color => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Transactions, Budgets, RecurringRules, Categories])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createSyncIndexes();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(budgets);
            await m.createTable(recurringRules);
          }
          if (from < 3) {
            // Add sync columns, then give every existing row an id and mark it changed so it uploads.
            // (Tables made just above for version 1 already have them.)
            await m.addColumn(transactions, transactions.updatedAt);
            await m.addColumn(transactions, transactions.deleted);
            await customStatement("ALTER TABLE transactions ADD COLUMN uid TEXT NOT NULL DEFAULT ''");
            if (from == 2) {
              await m.addColumn(budgets, budgets.updatedAt);
              await m.addColumn(budgets, budgets.deleted);
              await m.addColumn(recurringRules, recurringRules.updatedAt);
              await m.addColumn(recurringRules, recurringRules.deleted);
              await customStatement("ALTER TABLE recurring_rules ADD COLUMN uid TEXT NOT NULL DEFAULT ''");
            }
            final now = DateTime.now().millisecondsSinceEpoch;
            for (final table in ['transactions', 'recurring_rules']) {
              final rows = await customSelect("SELECT id FROM $table WHERE uid = ''").get();
              for (final r in rows) {
                await customUpdate('UPDATE $table SET uid = ?, updated_at = ? WHERE id = ?',
                    variables: [Variable.withString(newUid()), Variable.withInt(now), Variable.withInt(r.read<int>('id'))]);
              }
            }
            await customStatement('UPDATE budgets SET updated_at = $now');
          }
          if (from < 3) await _createSyncIndexes();
          if (from < 4) await m.createTable(categories);
        },
      );

  Future<void> _createSyncIndexes() async {
    await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS transactions_uid ON transactions (uid)');
    await customStatement('CREATE UNIQUE INDEX IF NOT EXISTS recurring_rules_uid ON recurring_rules (uid)');
  }

  static QueryExecutor _openConnection() => driftDatabase(name: 'money_app');
}
