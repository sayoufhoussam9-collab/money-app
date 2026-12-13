import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'l10n/app_localizations.dart';
import 'screens/home_shell.dart';
import 'settings_controller.dart';
import 'theme.dart';

class MoneyApp extends StatelessWidget {
  const MoneyApp({super.key, required this.settings, required this.data});

  final SettingsController settings;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      data: data,
      settings: settings,
      child: ListenableBuilder(
      listenable: settings,
      builder: (context, _) => MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: settings.themeMode,
        locale: settings.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: HomeShell(settings: settings),
      ),
      ),
    );
  }
}
