import '../models/order.dart';
import 'money.dart';
import 'time_format.dart';

/// Builds a CSV (spreadsheet) file of order records (FR-14).
class CsvBuilder {
  CsvBuilder._();

  static const headers = [
    'Reference', 'Submitted (MYT)', 'Customer name', 'Contact number', 'Fulfilment',
    'Address / pickup', 'Items', 'Subtotal (RM)', 'Delivery fee (RM)', 'Total (RM)',
    'Payment method', 'Payment status', 'Order status', 'Reason', 'Demo data',
  ];

  static String escape(String v) {
    // Prevent spreadsheet formula injection (e.g. a name starting with "=").
    var s = v;
    if (s.isNotEmpty && '=+-@'.contains(s[0])) s = "'$s";
    if (s.contains(RegExp(r'[",\n\r]'))) s = '"${s.replaceAll('"', '""')}"';
    return s;
  }

  static String build(List<Order> orders) {
    final rows = <List<String>>[headers];
    for (final o in orders) {
      rows.add([
        o.ref,
        MyTime.iso(o.createdAt),
        o.customerName,
        o.customerPhone,
        o.fulfilment.label,
        o.fulfilment.id == 'delivery' ? o.address : o.pickupLocation,
        o.itemsSummary,
        Money.plain(o.subtotalSen),
        Money.plain(o.deliveryFeeSen),
        Money.plain(o.totalSen),
        o.paymentMethod.label,
        o.paymentStatus.label,
        o.status.label,
        o.statusReason,
        o.isDemo ? 'yes' : 'no',
      ]);
    }
    // ﻿ makes Excel open the file as UTF-8 (so "–" and "×" show correctly).
    return '﻿${rows.map((r) => r.map(escape).join(',')).join('\r\n')}\r\n';
  }
}
