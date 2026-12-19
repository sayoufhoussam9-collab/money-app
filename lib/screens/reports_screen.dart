import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/database.dart';
import '../data/transaction_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/money_text.dart';

/// Donut of this month's spending by category, and income vs spending for 6 months.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _month = TransactionRepository.monthStart(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final repo = AppScope.of(context).repo;
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('reportsPrevMonth'),
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
            ),
            Expanded(
              child: Text(DateFormat.yMMMM(locale).format(_month),
                  textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: isCurrentMonth ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            ),
          ],
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.spendingByCategory, style: theme.textTheme.titleMedium),
                const SizedBox(height: 12),
                StreamBuilder<List<Transaction>>(
                  stream: repo.watchMonth(_month),
                  builder: (context, snap) {
                    final totals = TransactionRepository.spendingByCategory(snap.data ?? const []);
                    if (totals.isEmpty) return EmptyState(icon: Icons.pie_chart_outline, text: l.noSpendingThisMonth);
                    return _CategoryDonut(totals: totals);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.lastSixMonths, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _Legend(color: AppColors.income, label: l.income),
                    const SizedBox(width: 16),
                    _Legend(color: AppColors.expense, label: l.spending),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<List<MonthTotals>>(
                  stream: repo.watchMonthlyTotals(_month),
                  builder: (context, snap) {
                    final months = snap.data;
                    if (months == null) return const SizedBox(height: 200);
                    return _MonthBars(months: months, locale: locale);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryDonut extends StatelessWidget {
  const _CategoryDonut({required this.totals});

  final List<CategoryTotal> totals;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final total = totals.fold<int>(0, (sum, t) => sum + t.cents);
    final theme = Theme.of(context);

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 60,
                  sections: [
                    for (final t in totals)
                      PieChartSectionData(
                        value: t.cents.toDouble(),
                        color: categoryById(t.categoryId).color,
                        radius: 34,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(formatCents(total),
                    key: const Key('donutTotal'),
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final t in totals)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(categoryById(t.categoryId).icon, color: categoryById(t.categoryId).color, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(categoryById(t.categoryId).label(l))),
                Text('${(t.cents * 100 / total).round()}%', style: theme.textTheme.bodySmall),
                const SizedBox(width: 12),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(formatCents(t.cents), style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.months, required this.locale});

  final List<MonthTotals> months;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxCents = months.fold<int>(0, (m, t) => [m, t.incomeCents, t.expenseCents].reduce((a, b) => a > b ? a : b));
    final maxY = maxCents == 0 ? 100.0 : maxCents / 100 * 1.15;

    // Months read left to right (oldest first) in both languages, like a timeline.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 220,
        child: BarChart(
          BarChartData(
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 0.5),
            ),
            borderData: FlBorderData(show: false),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                  formatMoney(rod.toY),
                  TextStyle(color: rod.color, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (value, meta) => value == meta.max
                      ? const SizedBox.shrink()
                      : Text(_short(value), style: theme.textTheme.labelSmall),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final i = value.toInt();
                    if (i < 0 || i >= months.length) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(DateFormat.MMM(locale).format(months[i].month), style: theme.textTheme.labelSmall),
                    );
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < months.length; i++)
                BarChartGroupData(
                  x: i,
                  barsSpace: 3,
                  barRods: [
                    BarChartRodData(
                      toY: months[i].incomeCents / 100,
                      color: AppColors.income,
                      width: 10,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                    ),
                    BarChartRodData(
                      toY: months[i].expenseCents / 100,
                      color: AppColors.expense,
                      width: 10,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 1500 -> $1.5k
  static String _short(double v) => v >= 1000 ? '\$${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k' : '\$${v.toStringAsFixed(0)}';
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}
