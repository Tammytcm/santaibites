/// How the customer receives the order.
enum Fulfilment {
  delivery('delivery', 'Delivery'),
  pickup('pickup', 'Pick up');

  const Fulfilment(this.id, this.label);

  /// Value stored in Firestore.
  final String id;

  /// Text shown to users.
  final String label;

  static Fulfilment fromId(String? id) =>
      Fulfilment.values.firstWhere((f) => f.id == id, orElse: () => Fulfilment.delivery);
}
