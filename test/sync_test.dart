import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_app/app_scope.dart';
import 'package:money_app/data/category_repository.dart';
import 'package:money_app/data/database.dart';
import 'package:money_app/data/recurring_repository.dart';
import 'package:money_app/data/sync_service.dart';
import 'package:money_app/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A pretend Supabase: keeps rows in memory and stamps synced_at like the server trigger.
class FakeRemote implements RemoteStore {
  final tables = <String, Map<String, Map<String, dynamic>>>{};
  var _clock = 0;
  bool offline = false;

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict}) async {
    if (offline) throw Exception('offline');
    final t = tables.putIfAbsent(table, () => {});
    for (final r in rows) {
      final key = onConflict.split(',').map((c) => r[c]).join('|');
      _clock++;
      t[key] = {...r, 'synced_at': '2026-01-01T00:00:00.${_clock.toString().padLeft(6, '0')}Z'};
    }
  }

  @override
  Future<List<Map<String, dynamic>>> changedSince(String table, String? since) async {
    if (offline) throw Exception('offline');
    final rows = (tables[table]?.values ?? const <Map<String, dynamic>>[])
        .where((r) => since == null || (r['synced_at'] as String).compareTo(since) > 0)
        .toList()
      ..sort((a, b) => (a['synced_at'] as String).compareTo(b['synced_at'] as String));
    return rows;
  }
}

AppData _device() => AppData(AppDatabase(NativeDatabase.memory()));

Future<List<Transaction>> _visible(AppData d) =>
    (d.db.select(d.db.transactions)..where((t) => t.deleted.equals(false))).get();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a transaction added on phone A shows up on phone B, then edits and deletes follow', () async {
    final remote = FakeRemote();
    final a = _device(), b = _device();
    addTearDown(() async {
      await a.db.close();
      await b.db.close();
    });
    final syncA = SyncService(a.db, remote, userId: 'u1', deviceTag: 'A');
    final syncB = SyncService(b.db, remote, userId: 'u1', deviceTag: 'B');

    await a.transactions.add(type: TransactionType.expense, amountCents: 1500, categoryId: 'food', note: 'Pizza', date: DateTime(2026, 12, 1));
    await syncA.sync();
    await syncB.sync();
    var onB = await _visible(b);
    expect(onB.single.note, 'Pizza');
    expect(onB.single.amountCents, 1500);

    // Edit on B (a little later), sync both ways.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await b.transactions.update(onB.single.copyWith(amountCents: 1800));
    await syncB.sync();
    await syncA.sync();
    expect((await _visible(a)).single.amountCents, 1800);

    // Delete on A reaches B.
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await a.transactions.delete((await _visible(a)).single.id);
    await syncA.sync();
    await syncB.sync();
    expect(await _visible(b), isEmpty);
  });

  test('when both phones change the same item, the newest change wins', () async {
    final remote = FakeRemote();
    final a = _device(), b = _device();
    addTearDown(() async {
      await a.db.close();
      await b.db.close();
    });
    final syncA = SyncService(a.db, remote, userId: 'u1', deviceTag: 'A');
    final syncB = SyncService(b.db, remote, userId: 'u1', deviceTag: 'B');
    await a.transactions.add(type: TransactionType.expense, amountCents: 1000, categoryId: 'fun', date: DateTime(2026, 12, 3));
    await syncA.sync();
    await syncB.sync();
    final onA = (await _visible(a)).single;
    final onB = (await _visible(b)).single;

    await a.transactions.update(onA.copyWith(amountCents: 2000)); // older change
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await b.transactions.update(onB.copyWith(amountCents: 3000)); // newer change

    await syncA.sync();
    await syncB.sync();
    await syncA.sync();
    expect((await _visible(a)).single.amountCents, 3000);
    expect((await _visible(b)).single.amountCents, 3000);
  });

  test('budgets and repeating items sync, and two phones do not duplicate rent', () async {
    final remote = FakeRemote();
    final a = _device(), b = _device();
    addTearDown(() async {
      await a.db.close();
      await b.db.close();
    });
    final syncA = SyncService(a.db, remote, userId: 'u1', deviceTag: 'A');
    final syncB = SyncService(b.db, remote, userId: 'u1', deviceTag: 'B');

    await a.budgets.setLimit('food', 30000);
    await a.recurring.addRule(
      type: TransactionType.expense,
      amountCents: 50000,
      categoryId: 'rent',
      frequency: RepeatFrequency.monthly,
      start: DateTime(2026, 11, 1),
      now: DateTime(2026, 11, 2),
    );
    await syncA.sync();
    await syncB.sync();

    final budgetsB = await (b.db.select(b.db.budgets)..where((x) => x.deleted.equals(false))).get();
    expect(budgetsB.single.limitCents, 30000);
    final rulesB = await b.recurring.watchRules().first;
    expect(rulesB.single.nextDate, DateTime(2026, 12, 1));

    // Both phones open the app on Dec 2 while offline: both add December's rent.
    remote.offline = true;
    await a.recurring.processDue(now: DateTime(2026, 12, 2));
    await b.recurring.processDue(now: DateTime(2026, 12, 2));
    remote.offline = false;
    await syncA.sync();
    await syncB.sync();
    await syncA.sync();
    final rentA = (await _visible(a)).where((t) => t.categoryId == 'rent').toList();
    final rentB = (await _visible(b)).where((t) => t.categoryId == 'rent').toList();
    expect(rentA.length, 2); // November and December, once each
    expect(rentB.length, 2);
  });

  test('own categories and changes to ready ones sync to the other phone', () async {
    final remote = FakeRemote();
    final a = _device(), b = _device();
    addTearDown(() async {
      allCategories = defaultCategories;
      await a.db.close();
      await b.db.close();
    });
    final syncA = SyncService(a.db, remote, userId: 'u1', deviceTag: 'A');
    final syncB = SyncService(b.db, remote, userId: 'u1', deviceTag: 'B');

    final id = await a.categories.add(type: TransactionType.expense, name: 'Generator', iconKey: 'power', color: categoryColors[1]);
    await a.categories.edit(categoryById('food'), name: 'Food & drinks', iconKey: 'coffee', color: categoryColors[0]);
    await a.categories.setHidden(categoryById('education'), true);
    await syncA.sync();
    await syncB.sync();

    final onB = buildCategories(await b.db.select(b.db.categories).get());
    Category find(String id) => onB.firstWhere((c) => c.id == id);
    expect(find(id).name, 'Generator');
    expect(find(id).iconKey, 'power');
    expect(find(id).isDefault, false);
    expect(find('food').name, 'Food & drinks');
    expect(find('education').hidden, true);
    // Own categories come before "Other".
    final expense = onB.where((c) => c.type == TransactionType.expense).toList();
    expect(expense.last.id, 'other_expense');
    expect(expense[expense.length - 2].id, id);
  });

  test('sync failure is reported and the next sync sends the changes', () async {
    final remote = FakeRemote()..offline = true;
    final a = _device();
    addTearDown(a.db.close);
    final sync = SyncService(a.db, remote, userId: 'u1');
    await a.transactions.add(type: TransactionType.income, amountCents: 100, categoryId: 'gift', date: DateTime(2026, 12, 5));
    await sync.sync();
    expect(sync.state, SyncState.error);
    remote.offline = false;
    await sync.sync();
    expect(sync.state, SyncState.idle);
    expect(remote.tables['transactions']!.length, 1);
  });

  test('upgrading a phone from version 2 keeps the data and gives it sync ids', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      raw.execute('''
        CREATE TABLE transactions (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, type INTEGER NOT NULL,
          amount_cents INTEGER NOT NULL, category_id TEXT NOT NULL, note TEXT NULL, date INTEGER NOT NULL,
          created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)));
        CREATE TABLE budgets (category_id TEXT NOT NULL, limit_cents INTEGER NOT NULL, PRIMARY KEY (category_id));
        CREATE TABLE recurring_rules (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, type INTEGER NOT NULL,
          amount_cents INTEGER NOT NULL, category_id TEXT NOT NULL, note TEXT NULL, frequency INTEGER NOT NULL,
          start_date INTEGER NOT NULL, next_date INTEGER NOT NULL);
        INSERT INTO transactions (type, amount_cents, category_id, note, date) VALUES (0, 1250, 'food', 'Old lunch', 1765000000);
        INSERT INTO transactions (type, amount_cents, category_id, note, date) VALUES (1, 90000, 'salary', NULL, 1765000000);
        INSERT INTO budgets VALUES ('food', 20000);
        INSERT INTO recurring_rules (type, amount_cents, category_id, frequency, start_date, next_date) VALUES (0, 50000, 'rent', 1, 1765000000, 1767000000);
        PRAGMA user_version = 2;
      ''');
    }));
    addTearDown(db.close);
    final txs = await db.select(db.transactions).get();
    expect(txs.length, 2);
    expect(txs.map((t) => t.uid).toSet().length, 2);
    expect(txs.every((t) => t.uid.length == 36 && t.updatedAt > 0 && !t.deleted), isTrue);
    final rule = await db.select(db.recurringRules).getSingle();
    expect(rule.uid.length, 36);
    final budget = await db.select(db.budgets).getSingle();
    expect(budget.limitCents, 20000);
    expect(budget.updatedAt, greaterThan(0));
    // New rows still get ids.
    final data = AppData(db);
    await data.transactions.add(type: TransactionType.expense, amountCents: 1, categoryId: 'food', date: DateTime.now());
    expect((await db.select(db.transactions).get()).map((t) => t.uid).toSet().length, 3);
  });
}
