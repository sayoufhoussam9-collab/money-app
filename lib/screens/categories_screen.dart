import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../l10n/app_localizations.dart';
import '../models/category.dart';

/// Lists the categories. Tap one to change its name, icon or color,
/// add your own with +, and hide the ones you don't use.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  TransactionType _type = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    AppScope.of(context); // redraw when categories change
    final shown = visibleCategories(_type);
    final hidden = allCategories.where((c) => c.hidden && c.type == _type).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.categories)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('addCategory'),
        onPressed: () => _openEditor(context, null),
        icon: const Icon(Icons.add),
        label: Text(l.addCategory),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          SegmentedButton<TransactionType>(
            segments: [
              ButtonSegment(value: TransactionType.expense, label: Text(l.expense)),
              ButtonSegment(value: TransactionType.income, label: Text(l.income)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final c in shown)
                  ListTile(
                    key: Key('category-${c.id}'),
                    leading: _CategoryAvatar(category: c),
                    title: Text(c.label(l)),
                    onTap: () => _openEditor(context, c),
                    trailing: c.isOther
                        ? null
                        : IconButton(
                            key: Key('hide-${c.id}'),
                            tooltip: l.hide,
                            icon: const Icon(Icons.visibility_off_outlined),
                            onPressed: () => AppScope.of(context).data.categories.setHidden(c, true),
                          ),
                  ),
              ],
            ),
          ),
          if (hidden.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(l.hiddenCategories, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l.hiddenCategoriesNote, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final c in hidden)
                    ListTile(
                      key: Key('hidden-${c.id}'),
                      leading: Opacity(opacity: 0.5, child: _CategoryAvatar(category: c)),
                      title: Text(c.label(l)),
                      trailing: TextButton(
                        key: Key('show-${c.id}'),
                        onPressed: () => AppScope.of(context).data.categories.setHidden(c, false),
                        child: Text(l.show),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, Category? existing) async {
    final repo = AppScope.of(context).data.categories;
    final result = await showDialog<_EditResult>(
      context: context,
      builder: (_) => _CategoryDialog(existing: existing),
    );
    if (result == null) return;
    if (existing == null) {
      await repo.add(type: _type, name: result.name, iconKey: result.iconKey, color: result.color);
    } else {
      await repo.edit(existing, name: result.name, iconKey: result.iconKey, color: result.color);
    }
  }
}

class _CategoryAvatar extends StatelessWidget {
  const _CategoryAvatar({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        backgroundColor: category.color.withValues(alpha: 0.15),
        child: Icon(category.icon, color: category.color),
      );
}

class _EditResult {
  const _EditResult(this.name, this.iconKey, this.color);
  final String name;
  final String iconKey;
  final Color color;
}

/// Name, icon and color for a new or existing category.
class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.existing});

  final Category? existing;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _name;
  late String _iconKey;
  late Color _color;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _iconKey = e?.iconKey ?? _keyForIcon(e?.icon) ?? 'other';
    _color = e?.color ?? categoryColors.first;
  }

  static String? _keyForIcon(IconData? icon) {
    if (icon == null) return null;
    for (final entry in categoryIcons.entries) {
      if (entry.value == icon) return entry.key;
    }
    return null;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final e = widget.existing;
    // Your own categories need a name. Ready ones keep their ready name when left empty.
    if ((e == null || !e.isDefault) && _name.text.trim().isEmpty) {
      setState(() => _showError = true);
      return;
    }
    Navigator.of(context).pop(_EditResult(_name.text, _iconKey, _color));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final e = widget.existing;
    final hint = e != null && e.isDefault ? e.defaultLabel(l) : null;

    return AlertDialog(
      title: Text(e == null ? l.addCategory : l.editCategory),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('categoryNameField'),
                controller: _name,
                autofocus: e == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l.categoryName,
                  hintText: hint,
                  floatingLabelBehavior: hint != null ? FloatingLabelBehavior.always : null,
                  errorText: _showError ? l.nameRequired : null,
                ),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              Text(l.icon, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final entry in categoryIcons.entries)
                    IconButton(
                      key: Key('icon-${entry.key}'),
                      isSelected: entry.key == _iconKey,
                      style: IconButton.styleFrom(
                        backgroundColor: entry.key == _iconKey ? _color.withValues(alpha: 0.2) : null,
                      ),
                      icon: Icon(entry.value, color: entry.key == _iconKey ? _color : null),
                      onPressed: () => setState(() => _iconKey = entry.key),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(l.color, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categoryColors)
                    InkWell(
                      key: Key('color-${c.toARGB32()}'),
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _color = c),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: c,
                        child: c == _color ? const Icon(Icons.check, color: Colors.white, size: 18) : null,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.cancel)),
        FilledButton(key: const Key('saveCategory'), onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
