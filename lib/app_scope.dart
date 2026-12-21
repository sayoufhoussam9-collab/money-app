import 'package:material_ui/material_ui.dart';

import 'data/account_controller.dart';
import 'data/budget_repository.dart';
import 'data/category_repository.dart';
import 'data/database.dart';
import 'data/recurring_repository.dart';
import 'data/transaction_repository.dart';
import 'settings_controller.dart';

/// All data access in one place.
class AppData {
  AppData(this.db)
      : transactions = TransactionRepository(db),
        budgets = BudgetRepository(db),
        recurring = RecurringRepository(db),
        categories = CategoryRepository(db);

  final AppDatabase db;
  final TransactionRepository transactions;
  final BudgetRepository budgets;
  final RecurringRepository recurring;
  final CategoryRepository categories;

  /// Null when cloud sync is not set up in this build.
  AccountController? account;
}

/// Gives every screen access to the data and the settings.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.data, required this.settings, this.categoriesVersion = 0, required super.child});

  final AppData data;
  final SettingsController settings;

  /// Changes when categories are edited, so every screen that uses AppScope redraws.
  final int categoriesVersion;

  TransactionRepository get repo => data.transactions;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => data != oldWidget.data || settings != oldWidget.settings || categoriesVersion != oldWidget.categoriesVersion;
}
