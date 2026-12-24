/// Whether Santai Bites is taking orders right now (FR-03, FR-10).
enum BusinessStatus {
  open('open', 'Open', 'We are open', 'Customers can order.'),
  paused('paused', 'Paused', 'Too busy right now', 'Please try again later.'),
  closed('closed', 'Closed', 'We are closed', 'You cannot order now.');

  const BusinessStatus(this.id, this.label, this.headline, this.customerMessage);
  final String id;
  final String label;
  final String headline;
  final String customerMessage;

  bool get acceptsOrders => this == BusinessStatus.open;

  static BusinessStatus fromId(String? id) =>
      BusinessStatus.values.firstWhere((s) => s.id == id, orElse: () => BusinessStatus.closed);
}
