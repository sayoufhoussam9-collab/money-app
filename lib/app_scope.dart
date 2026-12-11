import 'package:material_ui/material_ui.dart';

import 'data/transaction_repository.dart';
import 'settings_controller.dart';

/// Gives every screen access to the data and the settings.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repo, required this.settings, required super.child});

  final TransactionRepository repo;
  final SettingsController settings;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => repo != oldWidget.repo || settings != oldWidget.settings;
}
