import 'package:material_ui/material_ui.dart';

import '../data/budget_repository.dart';
import '../theme.dart';

Color budgetColor(BudgetLevel level) => switch (level) {
      BudgetLevel.ok => AppColors.income,
      BudgetLevel.warning => AppColors.warning,
      BudgetLevel.over => AppColors.expense,
    };

class BudgetBar extends StatelessWidget {
  const BudgetBar({super.key, required this.status});

  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: status.ratio.clamp(0, 1).toDouble(),
        minHeight: 10,
        color: budgetColor(status.level),
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
    );
  }
}
