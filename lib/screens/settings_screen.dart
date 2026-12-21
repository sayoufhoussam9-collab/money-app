import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/csv_export.dart';
import '../l10n/app_localizations.dart';
import '../settings_controller.dart';
import 'account_screen.dart';
import 'categories_screen.dart';
import 'recurring_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l.language),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'ar', label: Text('العربية')),
                  ],
                  selected: {settings.locale?.languageCode ?? Localizations.localeOf(context).languageCode},
                  onSelectionChanged: (s) => settings.setLocale(Locale(s.first)),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.brightness_6_outlined),
              title: Text(l.theme),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(l.themeSystem)),
                    ButtonSegment(value: ThemeMode.light, label: Text(l.themeLight)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(l.themeDark)),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (s) => settings.setThemeMode(s.first),
                ),
              ),
            ),
            const Divider(),
            if (AppScope.of(context).data.account case final account?)
              ListenableBuilder(
                listenable: account,
                builder: (context, _) => ListTile(
                  key: const Key('accountTile'),
                  leading: Icon(account.loggedIn ? Icons.cloud_done_outlined : Icons.cloud_outlined),
                  title: Text(l.account),
                  subtitle: Text(account.loggedIn ? (account.user?.email ?? '') : l.accountSubtitleOff),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => AccountScreen(account: account))),
                ),
              ),
            ListTile(
              key: const Key('categoriesTile'),
              leading: const Icon(Icons.category_outlined),
              title: Text(l.categories),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            ),
            ListTile(leading: const Icon(Icons.repeat), title: Text(l.repeatingItems), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RecurringScreen()))),
            ListTile(leading: const Icon(Icons.file_download_outlined), title: Text(l.exportCsv), onTap: () => _export(context)),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final items = await AppScope.of(context).repo.all();
    if (items.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l.exportEmpty)));
      return;
    }
    try {
      await shareCsv(items, l);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.exportFailed)));
    }
  }
}
