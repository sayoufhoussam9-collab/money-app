import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum TransactionType { expense, income }

/// A spending or income category: one of the ready ones, or one the person made.
class Category {
  const Category({
    required this.id,
    required this.type,
    required this.icon,
    required this.color,
    this.iconKey,
    this.name,
    this.hidden = false,
    this.isDefault = true,
  });

  final String id;
  final TransactionType type;
  final IconData icon;
  final Color color;

  /// Key in [categoryIcons] when the person picked the icon.
  final String? iconKey;

  /// The person's own name. Null means the ready name in the app's language.
  final String? name;

  /// Hidden categories are not offered for new items, but old items still show them.
  final bool hidden;

  /// True for the ready categories that come with the app.
  final bool isDefault;

  /// "Other" can't be hidden: it is used when nothing else fits.
  bool get isOther => id == 'other_expense' || id == 'other_income';

  String label(AppLocalizations l) {
    final n = name?.trim();
    if (n != null && n.isNotEmpty) return n;
    return defaultLabel(l);
  }

  String defaultLabel(AppLocalizations l) => switch (id) {
        'food' => l.catFood,
        'transport' => l.catTransport,
        'bills' => l.catBills,
        'rent' => l.catRent,
        'shopping' => l.catShopping,
        'health' => l.catHealth,
        'fun' => l.catFun,
        'education' => l.catEducation,
        'savings' => l.catSavings,
        'loan_payment' => l.catLoanPayment,
        'salary' => l.catSalary,
        'gift' => l.catGift,
        'extra' => l.catExtra,
        'savings_payout' => l.catSavingsPayout,
        'loan_received' => l.catLoanReceived,
        _ => isDefault ? l.catOther : '?',
      };
}

/// Icons the person can pick for a category. The key is what is saved and synced.
const categoryIcons = <String, IconData>{
  'restaurant': Icons.restaurant,
  'coffee': Icons.local_cafe,
  'grocery': Icons.local_grocery_store,
  'car': Icons.directions_car,
  'fuel': Icons.local_gas_station,
  'bus': Icons.directions_bus,
  'bill': Icons.receipt_long,
  'power': Icons.bolt,
  'phone': Icons.phone_android,
  'wifi': Icons.wifi,
  'home': Icons.home,
  'shopping': Icons.shopping_bag,
  'clothes': Icons.checkroom,
  'health': Icons.favorite,
  'medicine': Icons.medication,
  'fun': Icons.celebration,
  'sport': Icons.sports_soccer,
  'school': Icons.school,
  'child': Icons.child_care,
  'pet': Icons.pets,
  'gift': Icons.card_giftcard,
  'savings': Icons.savings,
  'bank': Icons.account_balance,
  'loan': Icons.handshake,
  'money': Icons.payments,
  'work': Icons.work,
  'card': Icons.add_card,
  'travel': Icons.flight,
  'charity': Icons.volunteer_activism,
  'tools': Icons.build,
  'other': Icons.more_horiz,
};

/// Colors the person can pick for a category.
const categoryColors = <Color>[
  Color(0xFFE67E22),
  Color(0xFFD64545),
  Color(0xFFE84393),
  Color(0xFF9B59B6),
  Color(0xFF6C5CE7),
  Color(0xFF0984E3),
  Color(0xFF3498DB),
  Color(0xFF00B894),
  Color(0xFF1B8A5A),
  Color(0xFF16A085),
  Color(0xFFF2A007),
  Color(0xFF34495E),
  Color(0xFF7F8C8D),
];

const defaultCategories = <Category>[
  Category(id: 'food', type: TransactionType.expense, icon: Icons.restaurant, color: Color(0xFFE67E22)),
  Category(id: 'transport', type: TransactionType.expense, icon: Icons.directions_car, color: Color(0xFF3498DB)),
  Category(id: 'bills', type: TransactionType.expense, icon: Icons.receipt_long, color: Color(0xFF9B59B6)),
  Category(id: 'rent', type: TransactionType.expense, icon: Icons.home, color: Color(0xFF34495E)),
  Category(id: 'shopping', type: TransactionType.expense, icon: Icons.shopping_bag, color: Color(0xFFE84393)),
  Category(id: 'health', type: TransactionType.expense, icon: Icons.favorite, color: Color(0xFFD64545)),
  Category(id: 'fun', type: TransactionType.expense, icon: Icons.celebration, color: Color(0xFF00B894)),
  Category(id: 'education', type: TransactionType.expense, icon: Icons.school, color: Color(0xFF0984E3)),
  Category(id: 'savings', type: TransactionType.expense, icon: Icons.savings, color: Color(0xFF6C5CE7)),
  Category(id: 'loan_payment', type: TransactionType.expense, icon: Icons.handshake, color: Color(0xFF16A085)),
  Category(id: 'other_expense', type: TransactionType.expense, icon: Icons.more_horiz, color: Color(0xFF7F8C8D)),
  Category(id: 'salary', type: TransactionType.income, icon: Icons.work, color: Color(0xFF1B8A5A)),
  Category(id: 'gift', type: TransactionType.income, icon: Icons.card_giftcard, color: Color(0xFFF2A007)),
  Category(id: 'extra', type: TransactionType.income, icon: Icons.add_card, color: Color(0xFF16A085)),
  Category(id: 'savings_payout', type: TransactionType.income, icon: Icons.savings, color: Color(0xFF6C5CE7)),
  Category(id: 'loan_received', type: TransactionType.income, icon: Icons.handshake, color: Color(0xFF0984E3)),
  Category(id: 'other_income', type: TransactionType.income, icon: Icons.more_horiz, color: Color(0xFF7F8C8D)),
];

/// The categories in use now: the ready ones with the person's changes, then their own.
/// [CategoryRepository] keeps this up to date.
List<Category> allCategories = defaultCategories;

/// Categories to offer for new items of [type] (hidden ones left out).
List<Category> visibleCategories([TransactionType? type]) =>
    [for (final c in allCategories) if (!c.hidden && (type == null || c.type == type)) c];

Category categoryById(String id) {
  for (final c in allCategories) {
    if (c.id == id) return c;
  }
  return allCategories.firstWhere((c) => c.id == 'other_expense', orElse: () => defaultCategories.last);
}
