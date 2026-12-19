import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../l10n/app_localizations.dart';
import '../settings_controller.dart';
import 'add_transaction_sheet.dart';
import 'budgets_screen.dart';
import 'home_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

/// Main frame: bottom bar with 4 tabs and a big "+" button in the middle.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.settings});

  final SettingsController settings;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () async {
        final data = AppScope.of(context).data;
        await data.recurring.processDue();
        await data.account?.sync?.sync();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final titles = [l.navHome, l.navTransactions, l.navBudgets, l.navReports];
    const pages = [HomeScreen(), TransactionsScreen(), BudgetsScreen(), ReportsScreen()];

    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? l.appTitle : titles[_index]),
        actions: [
          IconButton(
            tooltip: l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SettingsScreen(settings: widget.settings)),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: FloatingActionButton.large(
        tooltip: l.addTransaction,
        onPressed: () => showAddTransactionSheet(context),
        child: const Icon(Icons.add, size: 40),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _tab(0, Icons.home_outlined, Icons.home, titles[0]),
            _tab(1, Icons.list_alt_outlined, Icons.list_alt, titles[1]),
            const SizedBox(width: 72),
            _tab(2, Icons.pie_chart_outline, Icons.pie_chart, titles[2]),
            _tab(3, Icons.bar_chart_outlined, Icons.bar_chart, titles[3]),
          ],
        ),
      ),
    );
  }

  Widget _tab(int i, IconData icon, IconData selected, String label) {
    final isSelected = _index == i;
    final color = isSelected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return IconButton(
      tooltip: label,
      isSelected: isSelected,
      icon: Icon(isSelected ? selected : icon, color: color),
      onPressed: () => setState(() => _index = i),
    );
  }
}
