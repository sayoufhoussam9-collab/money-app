import 'dart:async';

import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart' show ChangeNotifier, Color, Icons;

import '../models/category.dart';
import 'database.dart';

/// Reads and saves category changes, and keeps [allCategories] up to date.
class CategoryRepository extends ChangeNotifier {
  CategoryRepository(this.db);

  final AppDatabase db;
  StreamSubscription<List<CategoryRow>>? _watch;

  /// Goes up by one each time the categories change, so screens can redraw.
  int version = 0;

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  /// Loads the saved changes now, then follows changes (also ones from sync).
  Future<void> start() async {
    await reload();
    _watch ??= db.select(db.categories).watch().listen(_apply);
  }

  Future<void> reload() async => _apply(await db.select(db.categories).get());

  void _apply(List<CategoryRow> rows) {
    allCategories = buildCategories(rows);
    version++;
    notifyListeners();
  }

  /// Makes a new category of the person's own and returns its id.
  Future<String> add({required TransactionType type, required String name, required String iconKey, required Color color}) async {
    final id = newUid();
    await db.into(db.categories).insert(CategoriesCompanion.insert(
          id: id,
          type: type.index,
          name: Value(name.trim()),
          iconKey: Value(iconKey),
          color: Value(color.toARGB32()),
          updatedAt: Value(_now()),
        ));
    await reload();
    return id;
  }

  /// Changes the name, icon or color of any category (ready or own).
  Future<void> edit(Category c, {required String name, required String iconKey, required Color color}) async {
    final trimmed = name.trim();
    await db.into(db.categories).insertOnConflictUpdate(CategoriesCompanion.insert(
          id: c.id,
          type: c.type.index,
          // For a ready category, an empty or unchanged name keeps the ready name in both languages.
          name: Value(trimmed.isEmpty ? null : trimmed),
          iconKey: Value(iconKey),
          color: Value(color.toARGB32()),
          deleted: Value(c.hidden),
          updatedAt: Value(_now()),
        ));
    await reload();
  }

  /// Hides a category from the lists, or shows it again.
  Future<void> setHidden(Category c, bool hidden) async {
    if (c.isOther && hidden) return;
    final existing = await (db.select(db.categories)..where((r) => r.id.equals(c.id))).getSingleOrNull();
    if (existing == null) {
      await db.into(db.categories).insert(CategoriesCompanion.insert(
            id: c.id,
            type: c.type.index,
            deleted: Value(hidden),
            updatedAt: Value(_now()),
          ));
    } else {
      await (db.update(db.categories)..where((r) => r.id.equals(c.id)))
          .write(CategoriesCompanion(deleted: Value(hidden), updatedAt: Value(_now())));
    }
    await reload();
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }
}

/// The ready categories with the saved changes applied, then the person's own.
List<Category> buildCategories(List<CategoryRow> rows) {
  final byId = {for (final r in rows) r.id: r};
  final result = <Category>[];
  for (final d in defaultCategories) {
    final r = byId.remove(d.id);
    result.add(r == null ? d : _merge(d, r));
  }
  final own = byId.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  for (final r in own) {
    result.add(Category(
      id: r.id,
      type: TransactionType.values[r.type.clamp(0, 1)],
      icon: categoryIcons[r.iconKey] ?? Icons.more_horiz,
      iconKey: r.iconKey,
      color: r.color == null ? const Color(0xFF7F8C8D) : Color(r.color!),
      name: r.name,
      hidden: r.deleted,
      isDefault: false,
    ));
  }
  // Own categories go just before "Other" of the same type.
  int rank(Category c) => c.isOther ? 2 : (c.isDefault ? 0 : 1);
  final expense = result.where((c) => c.type == TransactionType.expense).toList();
  final income = result.where((c) => c.type == TransactionType.income).toList();
  for (final list in [expense, income]) {
    final order = {for (var i = 0; i < list.length; i++) list[i]: i};
    list.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : order[a]!.compareTo(order[b]!);
    });
  }
  return [...expense, ...income];
}

Category _merge(Category d, CategoryRow r) => Category(
      id: d.id,
      type: d.type,
      icon: categoryIcons[r.iconKey] ?? d.icon,
      iconKey: r.iconKey,
      color: r.color == null ? d.color : Color(r.color!),
      name: r.name,
      hidden: r.deleted && !d.isOther,
    );
