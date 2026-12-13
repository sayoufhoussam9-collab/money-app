import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'app_scope.dart';
import 'data/database.dart';
import 'settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsController();
  await settings.load();
  final data = AppData(AppDatabase());
  await data.recurring.processDue();
  runApp(MoneyApp(settings: settings, data: data));
}
