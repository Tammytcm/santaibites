import 'package:material_ui/material_ui.dart';

/// A menu category.
///
/// Three categories are built in. Operators can add more (for example Pasta):
/// a new category is simply stored on the menu item as its name, so there is
/// no extra collection. Names are compared without upper/lower case, so
/// "pasta" and "Pasta" are the same category.
@immutable
class MenuCategory {
  const MenuCategory._(this.id, this.label, this.icon);

  static const lokching = MenuCategory._('lokching', 'Lokching', Icons.kebab_dining);
  static const potato = MenuCategory._('potato', 'Potato', Icons.fastfood);

  /// Stored as 'drinks' (older data uses this id), shown as "Mojito".
  static const drinks = MenuCategory._('drinks', 'Mojito', Icons.local_bar);

  static const defaults = [lokching, potato, drinks];

  /// Longest category name allowed by firestore.rules.
  static const maxLength = 30;

  /// Value stored in Firestore.
  final String id;

  /// Text shown to users.
  final String label;
  final IconData icon;

  /// Reads a stored id, or a name typed by an operator.
  static MenuCategory fromId(String? id) {
    final name = (id ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) return lokching;
    final key = name.toLowerCase();
    for (final c in defaults) {
      if (c.id == key || c.label.toLowerCase() == key) return c;
    }
    return MenuCategory._(name, name, Icons.restaurant); // fallback icon
  }

  /// The three defaults plus every other category in [used].
  static List<MenuCategory> all(Iterable<MenuCategory> used) => ({...defaults, ...used}.toList()..sort(compare));

  /// Only the categories in [used], in menu order (for the customer tabs).
  static List<MenuCategory> inUse(Iterable<MenuCategory> used) => used.toSet().toList()..sort(compare);

  /// Defaults first, then added categories by name.
  static int compare(MenuCategory a, MenuCategory b) {
    int rank(MenuCategory c) {
      final i = defaults.indexOf(c);
      return i < 0 ? defaults.length : i;
    }

    final r = rank(a).compareTo(rank(b));
    return r != 0 ? r : a.id.toLowerCase().compareTo(b.id.toLowerCase());
  }

  @override
  bool operator ==(Object other) => other is MenuCategory && other.id.toLowerCase() == id.toLowerCase();

  @override
  int get hashCode => id.toLowerCase().hashCode;
}
