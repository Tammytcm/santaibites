import 'line_note.dart';

/// One line in the shopping cart (stored in the browser, not in Firestore).
class CartLine {
  const CartLine({
    required this.itemId,
    required this.name,
    required this.unitPriceSen,
    required this.qty,
    this.note = '',
    this.imageAsset = '',
    this.imageUrl = '',
    this.categoryId = '',
  });

  final String itemId;

  /// Name and price are a *display copy* only. Before checkout the cart is
  /// refreshed from the live menu, and Firestore rules re-check the price.
  final String name;
  final int unitPriceSen;
  final int qty;

  /// Choices and request in one text (see LineNote). The same item with a
  /// different note is a separate line.
  final String note;
  final String imageAsset;
  final String imageUrl;
  final String categoryId;

  int get lineTotalSen => unitPriceSen * qty;
  LineNote get lineNote => LineNote.decode(note);

  bool isSameLine(String itemId, String note) => this.itemId == itemId && this.note == note;

  CartLine copyWith({String? name, int? unitPriceSen, int? qty, String? note, String? imageAsset, String? imageUrl}) =>
      CartLine(
        itemId: itemId,
        name: name ?? this.name,
        unitPriceSen: unitPriceSen ?? this.unitPriceSen,
        qty: qty ?? this.qty,
        note: note ?? this.note,
        imageAsset: imageAsset ?? this.imageAsset,
        imageUrl: imageUrl ?? this.imageUrl,
        categoryId: categoryId,
      );

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'name': name,
        'unitPriceSen': unitPriceSen,
        'qty': qty,
        'note': note,
        'imageAsset': imageAsset,
        'imageUrl': imageUrl,
        'categoryId': categoryId,
      };

  static CartLine? tryFromJson(Map<String, dynamic> j) {
    try {
      return CartLine(
        itemId: j['itemId'] as String,
        name: j['name'] as String,
        unitPriceSen: j['unitPriceSen'] as int,
        qty: j['qty'] as int,
        note: (j['note'] ?? '') as String,
        imageAsset: (j['imageAsset'] ?? '') as String,
        imageUrl: (j['imageUrl'] ?? '') as String,
        categoryId: (j['categoryId'] ?? '') as String,
      );
    } catch (_) {
      return null; // Ignore corrupted browser data instead of crashing.
    }
  }
}
