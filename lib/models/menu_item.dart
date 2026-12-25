import 'package:cloud_firestore/cloud_firestore.dart';

import 'menu_category.dart';

/// A product on the menu. Stored in the `menu_items` collection.
class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.priceSen,
    this.imageAsset = '',
    this.imageUrl = '',
    this.available = true,
    this.visible = true,
    this.featured = false,
    this.stock,
    this.sortOrder = 0,
    this.isDemo = false,
    this.choices = const [],
    this.ingredients = '',
  });

  final String id;
  final String name;
  final MenuCategory category;
  final String description;

  /// Price in sen (RM 2.50 = 250). Integers avoid floating-point errors.
  final int priceSen;

  /// File name inside assets/images/menu/, e.g. "original_lokching.jpg".
  final String imageAsset;

  /// Optional web image link (https://...). Used when imageAsset is empty.
  final String imageUrl;

  /// Operator switch "Available to order".
  final bool available;

  /// Hidden items are not shown to customers at all (kept for order history).
  final bool visible;

  /// Shown under "Best sellers" on the home page.
  final bool featured;

  /// Remaining stock. null = stock is not tracked for this item.
  final int? stock;
  final int sortOrder;
  final bool isDemo;

  /// Texts a customer can pick, e.g. "No cheese" (at most 6, see LineNote).
  final List<String> choices;
  final String ingredients;

  bool get tracksStock => stock != null;

  /// Can a customer order this item right now?
  bool get canOrder => visible && available && (stock == null || stock! > 0);

  /// Not sold out (also for hidden items).
  bool get inStock => available && (stock == null || stock! > 0);

  /// The label operators see.
  String get stockLabel => !inStock ? 'Sold out' : (stock == null ? 'Available' : 'Available, $stock left');

  /// The label customers see.
  String get availabilityLabel {
    if (!visible) return 'Hidden';
    if (!available || (stock != null && stock! <= 0)) return 'Sold out';
    if (stock != null && stock! <= 5) return 'Only $stock left';
    return 'Available';
  }

  /// Largest quantity a customer may choose (max 20 per item per order).
  int get maxOrderQty => stock == null ? 20 : (stock! < 20 ? stock! : 20);

  factory MenuItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const {};
    return MenuItem(
      id: doc.id,
      name: (d['name'] ?? '') as String,
      category: MenuCategory.fromId(d['category'] as String?),
      description: (d['description'] ?? '') as String,
      priceSen: (d['priceSen'] ?? 0) as int,
      imageAsset: (d['imageAsset'] ?? '') as String,
      imageUrl: (d['imageUrl'] ?? '') as String,
      available: (d['available'] ?? false) as bool,
      visible: (d['visible'] ?? false) as bool,
      featured: (d['featured'] ?? false) as bool,
      stock: d['stock'] as int?,
      sortOrder: (d['sortOrder'] ?? 0) as int,
      isDemo: (d['isDemo'] ?? false) as bool,
      // Older items do not have these two fields.
      choices: ((d['choices'] ?? const []) as List).whereType<String>().toList(),
      ingredients: (d['ingredients'] ?? '') as String,
    );
  }

  /// Fields written by operators (timestamps are added by the repository).
  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category.id,
        'description': description,
        'priceSen': priceSen,
        'imageAsset': imageAsset,
        'imageUrl': imageUrl,
        'available': available,
        'visible': visible,
        'featured': featured,
        'stock': stock,
        'sortOrder': sortOrder,
        'isDemo': isDemo,
        'choices': choices,
        'ingredients': ingredients,
      };

  MenuItem copyWith({
    String? name,
    MenuCategory? category,
    String? description,
    int? priceSen,
    String? imageAsset,
    String? imageUrl,
    bool? available,
    bool? visible,
    bool? featured,
    int? Function()? stock,
    int? sortOrder,
    List<String>? choices,
    String? ingredients,
  }) =>
      MenuItem(
        id: id,
        name: name ?? this.name,
        category: category ?? this.category,
        description: description ?? this.description,
        priceSen: priceSen ?? this.priceSen,
        imageAsset: imageAsset ?? this.imageAsset,
        imageUrl: imageUrl ?? this.imageUrl,
        available: available ?? this.available,
        visible: visible ?? this.visible,
        featured: featured ?? this.featured,
        stock: stock != null ? stock() : this.stock,
        sortOrder: sortOrder ?? this.sortOrder,
        isDemo: isDemo,
        choices: choices ?? this.choices,
        ingredients: ingredients ?? this.ingredients,
      );
}
