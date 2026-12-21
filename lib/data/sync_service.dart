import 'dart:async';

import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart' show ChangeNotifier, debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';

/// The cloud side, kept small so tests can use a fake one.
abstract class RemoteStore {
  /// Insert or update rows of [table].
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict});

  /// Rows of [table] changed after [since] (server time, ISO text), oldest first.
  Future<List<Map<String, dynamic>>> changedSince(String table, String? since);
}

enum SyncState { idle, syncing, error }

/// Two-way sync: send rows changed on this phone, then bring rows changed elsewhere.
/// When the same row changed on two phones, the newest change (updated_at) wins.
class SyncService extends ChangeNotifier {
  SyncService(this.db, this.remote, {required this.userId, this.deviceTag = ''});

  final AppDatabase db;
  final RemoteStore remote;
  final String userId;

  /// Only for tests that pretend to be two phones in one process.
  final String deviceTag;

  SyncState state = SyncState.idle;
  DateTime? lastSyncedAt;
  Object? lastError;

  /// True when the cloud said "permission denied" (code 42501): the tables
  /// need the GRANT lines from supabase/schema.sql.
  bool get isPermissionError {
    final text = '$lastError';
    return text.contains('42501') || text.contains('permission denied');
  }

  Future<void>? _running;
  bool _again = false;
  StreamSubscription<void>? _watch;
  Timer? _debounce;

  String _key(String name) => 'sync$deviceTag.$userId.$name';

  /// Syncs now. If a sync is already running, one more runs after it.
  Future<void> sync() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    _running = _syncLoop().whenComplete(() => _running = null);
    return _running!;
  }

  Future<void> _syncLoop() async {
    do {
      _again = false;
      state = SyncState.syncing;
      notifyListeners();
      try {
        await _syncOnce();
        state = SyncState.idle;
        lastError = null;
        lastSyncedAt = DateTime.now();
      } catch (e) {
        state = SyncState.error;
        lastError = e;
        debugPrint('Sync failed: $e');
        _again = false; // try again on the next change or when the app opens
      }
      notifyListeners();
    } while (_again);
  }

  /// Syncs a few seconds after any local change, and stops when [stop] is called.
  void startAutoSync() {
    _watch ??= db.tableUpdates(TableUpdateQuery.onAllTables([db.transactions, db.budgets, db.recurringRules, db.categories])).listen((_) {
      if (_applying) return;
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 3), sync);
    });
  }

  void stop() {
    _watch?.cancel();
    _watch = null;
    _debounce?.cancel();
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }

  bool _applying = false;

  Future<void> _syncOnce() async {
    final prefs = await SharedPreferences.getInstance();
    await _push(prefs);
    await _pull(prefs);
  }

  // ---------- push ----------

  Future<void> _push(SharedPreferences prefs) async {
    final since = prefs.getInt(_key('pushedUpTo')) ?? 0;
    // Never move the mark past this phone's clock, so a row from a phone whose clock
    // is ahead cannot hide later changes made here.
    final cap = DateTime.now().millisecondsSinceEpoch;
    var maxSent = since;

    final txs = await (db.select(db.transactions)..where((t) => t.updatedAt.isBiggerThanValue(since))).get();
    if (txs.isNotEmpty) {
      await remote.upsert('transactions', [for (final t in txs) transactionToRemote(t, userId)], onConflict: 'uid');
      maxSent = [maxSent, ...txs.map((t) => t.updatedAt)].reduce(_max);
    }
    final budgets = await (db.select(db.budgets)..where((b) => b.updatedAt.isBiggerThanValue(since))).get();
    if (budgets.isNotEmpty) {
      await remote.upsert('budgets', [for (final b in budgets) budgetToRemote(b, userId)], onConflict: 'user_id,category_id');
      maxSent = [maxSent, ...budgets.map((b) => b.updatedAt)].reduce(_max);
    }
    final rules = await (db.select(db.recurringRules)..where((r) => r.updatedAt.isBiggerThanValue(since))).get();
    if (rules.isNotEmpty) {
      await remote.upsert('recurring_rules', [for (final r in rules) ruleToRemote(r, userId)], onConflict: 'uid');
      maxSent = [maxSent, ...rules.map((r) => r.updatedAt)].reduce(_max);
    }
    final cats = await (db.select(db.categories)..where((c) => c.updatedAt.isBiggerThanValue(since))).get();
    if (cats.isNotEmpty) {
      await remote.upsert('categories', [for (final c in cats) categoryToRemote(c, userId)], onConflict: 'user_id,id');
      maxSent = [maxSent, ...cats.map((c) => c.updatedAt)].reduce(_max);
    }
    await prefs.setInt(_key('pushedUpTo'), maxSent > cap ? cap : maxSent);
  }

  // ---------- pull ----------

  Future<void> _pull(SharedPreferences prefs) async {
    _applying = true;
    try {
      for (final table in ['categories', 'transactions', 'budgets', 'recurring_rules']) {
        final since = prefs.getString(_key('pulled.$table'));
        final rows = await remote.changedSince(table, since);
        if (rows.isEmpty) continue;
        await db.transaction(() async {
          for (final row in rows) {
            switch (table) {
              case 'transactions':
                await _mergeTransaction(row);
              case 'budgets':
                await _mergeBudget(row);
              case 'recurring_rules':
                await _mergeRule(row);
              case 'categories':
                await _mergeCategory(row);
            }
          }
        });
        await prefs.setString(_key('pulled.$table'), rows.last['synced_at'] as String);
      }
    } finally {
      _applying = false;
    }
  }

  Future<void> _mergeTransaction(Map<String, dynamic> r) async {
    final uid = r['uid'] as String;
    final local = await (db.select(db.transactions)..where((t) => t.uid.equals(uid))).getSingleOrNull();
    final remoteUpdated = _int(r['updated_at']);
    if (local != null && local.updatedAt >= remoteUpdated) return; // ours is newer (or the same)
    final companion = TransactionsCompanion(
      uid: Value(uid),
      type: Value(_int(r['type'])),
      amountCents: Value(_int(r['amount_cents'])),
      categoryId: Value(r['category_id'] as String),
      note: Value(r['note'] as String?),
      date: Value(_date(r['date'])),
      updatedAt: Value(remoteUpdated),
      deleted: Value(r['deleted'] as bool? ?? false),
    );
    if (local == null) {
      await db.into(db.transactions).insert(companion);
    } else {
      await (db.update(db.transactions)..where((t) => t.id.equals(local.id))).write(companion);
    }
  }

  Future<void> _mergeBudget(Map<String, dynamic> r) async {
    final categoryId = r['category_id'] as String;
    final local = await (db.select(db.budgets)..where((b) => b.categoryId.equals(categoryId))).getSingleOrNull();
    final remoteUpdated = _int(r['updated_at']);
    if (local != null && local.updatedAt >= remoteUpdated) return;
    await db.into(db.budgets).insertOnConflictUpdate(BudgetsCompanion(
          categoryId: Value(categoryId),
          limitCents: Value(_int(r['limit_cents'])),
          updatedAt: Value(remoteUpdated),
          deleted: Value(r['deleted'] as bool? ?? false),
        ));
  }

  Future<void> _mergeRule(Map<String, dynamic> r) async {
    final uid = r['uid'] as String;
    final local = await (db.select(db.recurringRules)..where((x) => x.uid.equals(uid))).getSingleOrNull();
    final remoteUpdated = _int(r['updated_at']);
    if (local != null && local.updatedAt >= remoteUpdated) return;
    final companion = RecurringRulesCompanion(
      uid: Value(uid),
      type: Value(_int(r['type'])),
      amountCents: Value(_int(r['amount_cents'])),
      categoryId: Value(r['category_id'] as String),
      note: Value(r['note'] as String?),
      frequency: Value(_int(r['frequency'])),
      startDate: Value(_date(r['start_date'])),
      nextDate: Value(_date(r['next_date'])),
      updatedAt: Value(remoteUpdated),
      deleted: Value(r['deleted'] as bool? ?? false),
    );
    if (local == null) {
      await db.into(db.recurringRules).insert(companion);
    } else {
      await (db.update(db.recurringRules)..where((x) => x.id.equals(local.id))).write(companion);
    }
  }

  Future<void> _mergeCategory(Map<String, dynamic> r) async {
    final id = r['id'] as String;
    final local = await (db.select(db.categories)..where((c) => c.id.equals(id))).getSingleOrNull();
    final remoteUpdated = _int(r['updated_at']);
    if (local != null && local.updatedAt >= remoteUpdated) return;
    await db.into(db.categories).insertOnConflictUpdate(CategoriesCompanion(
          id: Value(id),
          type: Value(_int(r['type'])),
          name: Value(r['name'] as String?),
          iconKey: Value(r['icon'] as String?),
          color: Value(r['color'] == null ? null : _int(r['color'])),
          updatedAt: Value(remoteUpdated),
          deleted: Value(r['deleted'] as bool? ?? false),
        ));
  }

  static int _max(int a, int b) => a > b ? a : b;
  static int _int(Object? v) => (v as num).toInt();
  static DateTime _date(Object? v) => DateTime.parse(v as String).toLocal();
}

// ---------- row <-> cloud format ----------

String _ts(DateTime d) => d.toUtc().toIso8601String();

Map<String, dynamic> transactionToRemote(Transaction t, String userId) => {
      'uid': t.uid,
      'user_id': userId,
      'type': t.type,
      'amount_cents': t.amountCents,
      'category_id': t.categoryId,
      'note': t.note,
      'date': _ts(t.date),
      'updated_at': t.updatedAt,
      'deleted': t.deleted,
    };

Map<String, dynamic> budgetToRemote(Budget b, String userId) => {
      'user_id': userId,
      'category_id': b.categoryId,
      'limit_cents': b.limitCents,
      'updated_at': b.updatedAt,
      'deleted': b.deleted,
    };

Map<String, dynamic> ruleToRemote(RecurringRule r, String userId) => {
      'uid': r.uid,
      'user_id': userId,
      'type': r.type,
      'amount_cents': r.amountCents,
      'category_id': r.categoryId,
      'note': r.note,
      'frequency': r.frequency,
      'start_date': _ts(r.startDate),
      'next_date': _ts(r.nextDate),
      'updated_at': r.updatedAt,
      'deleted': r.deleted,
    };

Map<String, dynamic> categoryToRemote(CategoryRow c, String userId) => {
      'user_id': userId,
      'id': c.id,
      'type': c.type,
      'name': c.name,
      'icon': c.iconKey,
      'color': c.color,
      'updated_at': c.updatedAt,
      'deleted': c.deleted,
    };
