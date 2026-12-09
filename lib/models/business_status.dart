/// Whether Santai Bites is taking orders right now (FR-03, FR-10).
enum BusinessStatus {
  open('open', 'Open', 'We are open', 'Taking orders now'),
  paused('paused', 'Paused', 'Ordering paused', 'You can browse the menu, but new orders are paused for a moment.'),
  closed('closed', 'Closed', 'We are closed', 'You can browse the menu. Ordering opens again during operating hours.');

  const BusinessStatus(this.id, this.label, this.headline, this.customerMessage);
  final String id;
  final String label;
  final String headline;
  final String customerMessage;

  bool get acceptsOrders => this == BusinessStatus.open;

  static BusinessStatus fromId(String? id) =>
      BusinessStatus.values.firstWhere((s) => s.id == id, orElse: () => BusinessStatus.closed);
}
