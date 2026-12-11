import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../widgets/empty_state.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.pie_chart_outline, text: AppLocalizations.of(context).budgetsEmpty);
}
