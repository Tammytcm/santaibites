import 'package:material_ui/material_ui.dart';

/// Menu categories from the storyboard (Figures 12 and 20): Lokching, Potato, Drinks.
/// They are fixed in code to keep the database simple. To add a category,
/// add a value here and in firestore.rules (function validCategory).
enum MenuCategory {
  lokching('lokching', 'Lokching', Icons.kebab_dining),
  potato('potato', 'Potato', Icons.fastfood),
  drinks('drinks', 'Drinks', Icons.local_bar);

  const MenuCategory(this.id, this.label, this.icon);
  final String id;
  final String label;
  final IconData icon;

  static MenuCategory fromId(String? id) =>
      MenuCategory.values.firstWhere((c) => c.id == id, orElse: () => MenuCategory.lokching);
}
