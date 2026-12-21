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
import '../widgets/transaction_tile.dart';
import 'add_transaction_sheet.dart';

/// All transactions of one month, grouped by day, with filter and search.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  DateTime _month = TransactionRepository.monthStart(DateTime.now());
  String? _categoryId; // null = all
  String _query = '';

  void _moveMonth(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta));

  List<Transaction> _filter(List<Transaction> items, AppLocalizations l) {
    final q = _query.trim().toLowerCase();
    return items.where((t) {
      if (_categoryId != null && t.categoryId != _categoryId) return false;
      if (q.isEmpty) return true;
      final label = categoryById(t.categoryId).label(l).toLowerCase();
      return (t.note ?? '').toLowerCase().contains(q) || label.contains(q);
    }).toList();
  }

  Future<void> _deleteWithUndo(Transaction t) async {
    final repo = AppScope.of(context).repo;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(t.id);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(l.deleted),
      action: SnackBarAction(label: l.undo, onPressed: () => repo.restore(t)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final repo = AppScope.of(context).repo;
    final locale = Localizations.localeOf(context).languageCode;
    final now = DateTime.now();
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;

    return Column(
      children: [
        // Month picker: < December 2026 >
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                key: const Key('prevMonth'),
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _moveMonth(-1),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM(locale).format(_month),
                  key: const Key('monthLabel'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                key: const Key('nextMonth'),
                icon: const Icon(Icons.chevron_right),
                onPressed: isCurrentMonth ? null : () => _moveMonth(1),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('searchField'),
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: l.search,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Compact filter button: a small icon, so it fits small phones in every language.
              PopupMenuButton<String>(
                key: const Key('categoryFilter'),
                tooltip: l.category,
                icon: Icon(
                  _categoryId == null ? Icons.filter_list : Icons.filter_alt,
                  color: _categoryId == null ? null : theme.colorScheme.primary,
                ),
                onSelected: (v) => setState(() => _categoryId = v.isEmpty ? null : v),
                itemBuilder: (_) => [
                  PopupMenuItem(value: '', child: Text(l.allCategories)),
                  for (final c in visibleCategories())
                    PopupMenuItem(
                      value: c.id,
                      child: Row(children: [Icon(c.icon, color: c.color, size: 18), const SizedBox(width: 8), Text(c.label(l))]),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (_categoryId != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                key: const Key('activeFilter'),
                avatar: Icon(categoryById(_categoryId!).icon, color: categoryById(_categoryId!).color, size: 18),
                label: Text(categoryById(_categoryId!).label(l)),
                onDeleted: () => setState(() => _categoryId = null),
              ),
            ),
          ),
        Expanded(
          child: StreamBuilder<List<Transaction>>(
            stream: repo.watchMonth(_month),
            builder: (context, snap) {
              final all = snap.data ?? const <Transaction>[];
              final items = _filter(all, l);
              final summary = TransactionRepository.summarize(items);
              if (items.isEmpty) {
                return EmptyState(icon: Icons.list_alt, text: all.isEmpty && _query.isEmpty && _categoryId == null && isCurrentMonth ? l.noTransactions : l.noResults);
              }
              final groups = <DateTime, List<Transaction>>{};
              for (final t in items) {
                groups.putIfAbsent(DateTime(t.date.year, t.date.month, t.date.day), () => []).add(t);
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                children: [
                  _MonthTotals(summary: summary),
                  for (final entry in groups.entries) ...[
                    _DayHeader(day: entry.key, items: entry.value),
                    Card(
                      child: Column(
                        children: [
                          for (final t in entry.value)
                            Dismissible(
                              key: ValueKey('tx_${t.id}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: AlignmentDirectional.centerEnd,
                                padding: const EdgeInsets.symmetric(horizontal: 20),
                                color: AppColors.expense,
                                child: const Icon(Icons.delete, color: Colors.white),
                              ),
                              onDismissed: (_) => _deleteWithUndo(t),
                              child: TransactionTile(
                                transaction: t,
                                onTap: () => showAddTransactionSheet(context, existing: t),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthTotals extends StatelessWidget {
  const _MonthTotals({required this.summary});

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget cell(String label, int cents, Color color) => Expanded(
          child: Column(
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(formatCents(cents), style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          cell(l.income, summary.incomeCents, AppColors.income),
          cell(l.spending, summary.expenseCents, AppColors.expense),
          cell(l.balance, summary.incomeCents - summary.expenseCents, Theme.of(context).colorScheme.onSurface),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.items});

  final DateTime day;
  final List<Transaction> items;

  @override
  Widget build(BuildContext context) {
    final s = TransactionRepository.summarize(items);
    final net = s.incomeCents - s.expenseCents;
    final style = Theme.of(context).textTheme.labelLarge;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Row(
        children: [
          Expanded(child: Text(friendlyDate(context, day), style: style)),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text('${net >= 0 ? '+' : '−'}${formatCents(net.abs())}', style: style),
          ),
        ],
      ),
    );
  }
}
