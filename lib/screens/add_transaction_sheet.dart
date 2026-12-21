import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/database.dart';
import '../data/recurring_repository.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';
import '../theme.dart';
import '../widgets/money_text.dart';
import '../widgets/transaction_tile.dart';

/// Opens the add sheet. Pass [existing] to edit a transaction instead.
Future<void> showAddTransactionSheet(BuildContext context, {Transaction? existing}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AddTransactionSheet(existing: existing),
  );
}

/// The 3-tap add screen: type the amount, pick a category, save.
class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({super.key, this.existing});

  final Transaction? existing;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late TransactionType _type;
  late String _amount;
  String? _categoryId;
  late DateTime _date;
  late final TextEditingController _note;
  bool _saving = false;
  RepeatFrequency? _repeat; // null = does not repeat

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e == null ? TransactionType.expense : TransactionType.values[e.type];
    _amount = e == null ? '' : centsToInput(e.amountCents);
    _categoryId = e?.categoryId;
    _date = e?.date ?? DateTime.now();
    _note = TextEditingController(text: e?.note ?? '');
  }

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

  bool get _canSave => !_saving && parseCents(_amount) > 0 && _categoryId != null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      // Keep the time of day so items on the same day stay in order.
      setState(() => _date = DateTime(picked.year, picked.month, picked.day, _date.hour, _date.minute));
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final data = AppScope.of(context).data;
    final repo = data.transactions;
    final cents = parseCents(_amount);
    final e = widget.existing;
    if (e == null && _repeat != null) {
      // Saves the rule; the app adds the transaction on each due date (today's right away).
      await data.recurring.addRule(
        type: _type,
        amountCents: cents,
        categoryId: _categoryId!,
        note: _note.text,
        frequency: _repeat!,
        start: _date,
      );
    } else if (e == null) {
      await repo.add(type: _type, amountCents: cents, categoryId: _categoryId!, note: _note.text, date: _date);
    } else {
      await repo.update(e.copyWith(
        type: _type.index,
        amountCents: cents,
        categoryId: _categoryId!,
        note: Value(_note.text),
        date: _date,
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.deleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await AppScope.of(context).repo.delete(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = _type == TransactionType.expense ? AppColors.expense : AppColors.income;
    final categories = visibleCategories(_type);
    // An old item may use a category that is hidden now: still show it.
    final current = categoryById(_categoryId ?? '');
    if (_categoryId == current.id && current.type == _type && !categories.contains(current)) categories.add(current);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isEdit)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(child: Text(l.editTransaction, style: theme.textTheme.titleMedium)),
                    IconButton(
                      key: const Key('deleteButton'),
                      tooltip: l.delete,
                      icon: const Icon(Icons.delete_outline, color: AppColors.expense),
                      onPressed: _delete,
                    ),
                  ],
                ),
              ),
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
                    key: const Key('noteField'),
                    controller: _note,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: l.note, border: const OutlineInputBorder(), isDense: true),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('dateButton'),
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(friendlyDate(context, _date)),
                ),
              ],
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.repeat, size: 20),
                  const SizedBox(width: 8),
                  Text(l.repeat),
                  const Spacer(),
                  DropdownButton<RepeatFrequency?>(
                    key: const Key('repeatDropdown'),
                    value: _repeat,
                    onChanged: (v) => setState(() => _repeat = v),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.repeatNever)),
                      DropdownMenuItem(value: RepeatFrequency.weekly, child: Text(l.repeatWeekly)),
                      DropdownMenuItem(value: RepeatFrequency.monthly, child: Text(l.repeatMonthly)),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _NumberPad(onKey: _press),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: color, minimumSize: const Size.fromHeight(52)),
              onPressed: _canSave ? _save : null,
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
