import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database.dart';
import 'data/transaction_repository.dart';
import 'settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsController();
  await settings.load();
  final repo = TransactionRepository(AppDatabase());
  runApp(MoneyApp(settings: settings, repo: repo));
}
