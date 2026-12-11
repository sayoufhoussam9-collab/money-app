import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../widgets/empty_state.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      EmptyState(icon: Icons.list_alt, text: AppLocalizations.of(context).noTransactions);
}
