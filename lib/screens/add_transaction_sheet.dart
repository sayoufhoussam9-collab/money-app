import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../theme.dart';

Future<void> showAddTransactionSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const AddTransactionSheet(),
  );
}

enum RepeatRule { never, weekly, monthly }

/// The 3-tap add screen: type the amount, pick a category, save.
class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  TransactionType _type = TransactionType.expense;
  String _amount = '';
  String? _categoryId;
  RepeatRule _repeat = RepeatRule.never;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _press(String key) {
    setState(() {
      if (key == '⌫') {
        if (_amount.isNotEmpty) _amount = _amount.substring(0, _amount.length - 1);
      } else if (key == '.') {
        if (!_amount.contains('.')) _amount = _amount.isEmpty ? '0.' : '$_amount.';
      } else {
        final parts = _amount.split('.');
        if (parts.length == 2 && parts[1].length >= 2) return; // max 2 decimals
        if (_amount.length >= 10) return;
        _amount = _amount == '0' ? key : _amount + key;
      }
    });
  }

  bool get _canSave => (double.tryParse(_amount) ?? 0) > 0 && _categoryId != null;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = _type == TransactionType.expense ? AppColors.expense : AppColors.income;
    final categories = defaultCategories.where((c) => c.type == _type).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<TransactionType>(
              segments: [
                ButtonSegment(value: TransactionType.expense, label: Text(l.expense), icon: const Icon(Icons.arrow_upward)),
                ButtonSegment(value: TransactionType.income, label: Text(l.income), icon: const Icon(Icons.arrow_downward)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _categoryId = null;
              }),
            ),
            const SizedBox(height: 16),
            // Amount is always shown left-to-right, also in Arabic.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                '\$${_amount.isEmpty ? '0' : _amount}',
                key: const Key('amountDisplay'),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayMedium?.copyWith(color: color, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            Text(l.category, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final c in categories)
                  _CategoryChip(
                    category: c,
                    label: c.label(l),
                    selected: _categoryId == c.id,
                    onTap: () => setState(() => _categoryId = c.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _note,
                    decoration: InputDecoration(labelText: l.note, border: const OutlineInputBorder(), isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<RepeatRule>(
                  value: _repeat,
                  icon: const Icon(Icons.repeat),
                  onChanged: (v) => setState(() => _repeat = v ?? RepeatRule.never),
                  items: [
                    DropdownMenuItem(value: RepeatRule.never, child: Text(l.repeatNever)),
                    DropdownMenuItem(value: RepeatRule.weekly, child: Text(l.repeatWeekly)),
                    DropdownMenuItem(value: RepeatRule.monthly, child: Text(l.repeatMonthly)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            _NumberPad(onKey: _press),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: color, minimumSize: const Size.fromHeight(52)),
              // Saving to the database comes in milestone 2.
              onPressed: _canSave ? () => Navigator.of(context).pop() : null,
              child: Text(l.save, style: const TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.label, required this.selected, required this.onTap});

  final Category category;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? category.color : Colors.transparent, width: 2),
          color: selected ? category.color.withValues(alpha: 0.12) : null,
        ),
        child: Column(
          children: [
            CircleAvatar(
              backgroundColor: category.color.withValues(alpha: 0.18),
              child: Icon(category.icon, color: category.color),
            ),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

class _NumberPad extends StatelessWidget {
  const _NumberPad({required this.onKey});

  final ValueChanged<String> onKey;

  static const _keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.4,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        children: [
          for (final k in _keys)
            FilledButton.tonal(
              key: Key('key_$k'),
              onPressed: () => onKey(k),
              child: Text(k, style: const TextStyle(fontSize: 22)),
            ),
        ],
      ),
    );
  }
}
