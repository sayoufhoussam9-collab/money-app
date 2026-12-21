import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'app_scope.dart';
import 'data/account_controller.dart';
import 'data/cloud_config.dart';
import 'data/database.dart';
import 'settings_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = SettingsController();
  await settings.load();
  final data = AppData(AppDatabase());
  await data.categories.start();
  await data.recurring.processDue();
  if (CloudConfig.enabled) {
    try {
      await Supabase.initialize(url: CloudConfig.url, publishableKey: CloudConfig.publishableKey);
      data.account = AccountController(data.db, Supabase.instance.client);
    } catch (_) {
      // No cloud this time; the app still works on the phone.
    }
  }
  runApp(MoneyApp(settings: settings, data: data));
}
