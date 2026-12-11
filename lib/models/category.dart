import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

enum TransactionType { expense, income }

/// A spending or income category. The starting list can be edited later.
class Category {
  const Category({
    required this.id,
    required this.type,
    required this.icon,
    required this.color,
  });

  final String id;
  final TransactionType type;
  final IconData icon;
  final Color color;

  String label(AppLocalizations l) => switch (id) {
        'food' => l.catFood,
        'transport' => l.catTransport,
        'bills' => l.catBills,
        'rent' => l.catRent,
        'shopping' => l.catShopping,
        'health' => l.catHealth,
        'fun' => l.catFun,
        'education' => l.catEducation,
        'salary' => l.catSalary,
        'gift' => l.catGift,
        'extra' => l.catExtra,
        _ => l.catOther,
      };
}

const defaultCategories = <Category>[
  Category(id: 'food', type: TransactionType.expense, icon: Icons.restaurant, color: Color(0xFFE67E22)),
  Category(id: 'transport', type: TransactionType.expense, icon: Icons.directions_car, color: Color(0xFF3498DB)),
  Category(id: 'bills', type: TransactionType.expense, icon: Icons.receipt_long, color: Color(0xFF9B59B6)),
  Category(id: 'rent', type: TransactionType.expense, icon: Icons.home, color: Color(0xFF34495E)),
  Category(id: 'shopping', type: TransactionType.expense, icon: Icons.shopping_bag, color: Color(0xFFE84393)),
  Category(id: 'health', type: TransactionType.expense, icon: Icons.favorite, color: Color(0xFFD64545)),
  Category(id: 'fun', type: TransactionType.expense, icon: Icons.celebration, color: Color(0xFF00B894)),
  Category(id: 'education', type: TransactionType.expense, icon: Icons.school, color: Color(0xFF0984E3)),
  Category(id: 'other_expense', type: TransactionType.expense, icon: Icons.more_horiz, color: Color(0xFF7F8C8D)),
  Category(id: 'salary', type: TransactionType.income, icon: Icons.work, color: Color(0xFF1B8A5A)),
  Category(id: 'gift', type: TransactionType.income, icon: Icons.card_giftcard, color: Color(0xFFF2A007)),
  Category(id: 'extra', type: TransactionType.income, icon: Icons.add_card, color: Color(0xFF16A085)),
  Category(id: 'other_income', type: TransactionType.income, icon: Icons.more_horiz, color: Color(0xFF7F8C8D)),
];

Category categoryById(String id) => defaultCategories.firstWhere(
      (c) => c.id == id,
      orElse: () => defaultCategories.firstWhere((c) => c.id == 'other_expense'),
    );
