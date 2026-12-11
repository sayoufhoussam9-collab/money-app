import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../widgets/empty_state.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.bar_chart, text: AppLocalizations.of(context).reportsEmpty);
}
