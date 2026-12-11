import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money_app/app.dart';
import 'package:money_app/data/database.dart';
import 'package:money_app/data/transaction_repository.dart';
import 'package:money_app/models/category.dart';
import 'package:money_app/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsController> _settings([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  final s = SettingsController();
  await s.load();
  return s;
}

TransactionRepository _repo() => TransactionRepository(AppDatabase(NativeDatabase.memory()));

/// Pumps the app and lets the database streams deliver.
Future<void> _pumpApp(WidgetTester tester, {String locale = 'en', TransactionRepository? repo}) async {
  final r = repo ?? _repo();
  // A tall phone screen (412 x 915), so the whole add sheet fits.
  tester.view.physicalSize = const Size(1236, 2745);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  addTearDown(() async {
    // Unmount first so the database streams are cancelled, then close for real.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => r.db.close());
  });
  await tester.pumpWidget(MoneyApp(settings: await _settings({'locale': locale}), repo: r));
  await tester.pumpAndSettle();
}

/// Lets real database work finish (it runs outside the test's fake clock), then redraws.
Future<void> _settleDb(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  final save = find.widgetWithText(FilledButton, 'Save');
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
}

Future<void> _addExpense(WidgetTester tester, List<String> keys, String category, {String? note}) async {
  await tester.tap(find.byIcon(Icons.add));
  await tester.pumpAndSettle();
  for (final k in keys) {
    await tester.tap(find.byKey(Key('key_$k')));
  }
  await tester.tap(find.text(category));
  if (note != null) await tester.enterText(find.byKey(const Key('noteField')), note);
  await tester.pump();
  await _tapSave(tester);
  await _settleDb(tester);
}

void main() {
  testWidgets('home shows balance in English', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Total balance'), findsOneWidget);
    expect(find.text(r'$0.00'), findsWidgets);
  });

  testWidgets('Arabic uses right-to-left layout', (tester) async {
    await _pumpApp(tester, locale: 'ar');
    expect(find.text('الرصيد الإجمالي'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('الرصيد الإجمالي')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('add an expense: it is saved and the balance goes down', (tester) async {
    final repo = _repo();
    await _pumpApp(tester, repo: repo);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();

    await _addExpense(tester, ['1', '2', '.', '5'], 'Food', note: 'Lunch');

    expect(find.byKey(const Key('balanceText')), findsOneWidget);
    expect(find.text(r'-$12.50'), findsOneWidget);
    expect(find.text('Lunch · Today'), findsOneWidget);

    final saved = (await tester.runAsync(() => repo.watchRecent().first))!;
    expect(saved.single.amountCents, 1250);
    expect(saved.single.categoryId, 'food');
    expect(saved.single.note, 'Lunch');
  });

  testWidgets('edit and delete a transaction', (tester) async {
    final repo = _repo();
    await tester.runAsync(() => repo.add(type: TransactionType.income, amountCents: 100000, categoryId: 'salary', date: DateTime.now()));
    await _pumpApp(tester, repo: repo);
    expect(find.text(r'$1,000.00'), findsWidgets);

    // Edit: change 1000 to 1200.
    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();
    expect(find.text('Edit transaction'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const Key('key_⌫')));
    }
    for (final k in ['1', '2', '0', '0']) {
      await tester.tap(find.byKey(Key('key_$k')));
    }
    await _tapSave(tester);
    await _settleDb(tester);
    expect(((await tester.runAsync(() => repo.watchRecent().first))!).single.amountCents, 120000);

    // Delete.
    await tester.tap(find.text('Salary'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('deleteButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await _settleDb(tester);
    expect((await tester.runAsync(() => repo.watchRecent().first))!, isEmpty);
  });

  testWidgets('transactions list: month, filter, search', (tester) async {
    final repo = _repo();
    final now = DateTime.now();
    await tester.runAsync(() => repo.add(type: TransactionType.expense, amountCents: 500, categoryId: 'food', note: 'Coffee', date: now));
    await tester.runAsync(() => repo.add(type: TransactionType.expense, amountCents: 2000, categoryId: 'transport', note: 'Taxi', date: now));
    await tester.runAsync(() => repo.add(type: TransactionType.expense, amountCents: 999, categoryId: 'fun', note: 'Old movie', date: DateTime(now.year, now.month - 1, 10)));
    await _pumpApp(tester, repo: repo);

    await tester.tap(find.byIcon(Icons.list_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Coffee'), findsOneWidget);
    expect(find.text('Taxi'), findsOneWidget);
    expect(find.text('Old movie'), findsNothing);

    await tester.enterText(find.byKey(const Key('searchField')), 'tax');
    await tester.pumpAndSettle();
    expect(find.text('Taxi'), findsOneWidget);
    expect(find.text('Coffee'), findsNothing);
    await tester.enterText(find.byKey(const Key('searchField')), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('prevMonth')));
    await tester.pumpAndSettle();
    expect(find.text('Old movie'), findsOneWidget);
    expect(find.text('Coffee'), findsNothing);
  });

  test('summary and money helpers', () {
    expect(TransactionRepository.monthStart(DateTime(2026, 12, 11)), DateTime(2026, 12));
    expect(TransactionRepository.nextMonthStart(DateTime(2026, 12, 11)), DateTime(2027, 1));
  });
}
