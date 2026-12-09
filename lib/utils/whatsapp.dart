import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';
import 'money.dart';
import 'validators.dart';

/// Builds WhatsApp links. The app never sends messages by itself: it only
/// opens WhatsApp with a prepared message that the user can review and send.
class WhatsApp {
  WhatsApp._();

  static Uri link({String phone = '', required String message}) {
    final number = phone.isEmpty ? '' : Validators.toWhatsApp(phone);
    return Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(message)}');
  }

  static Future<bool> open({String phone = '', required String message}) =>
      launchUrl(link(phone: phone, message: message), mode: LaunchMode.externalApplication);

  /// Customer -> Santai Bites about an order.
  static String customerEnquiry(Order o) =>
      'Hi Santai Bites, I have a question about my order ${o.ref} (${o.customerName}).';

  /// Operator -> runner. Only the information needed for delivery.
  static String runnerMessage(Order o) {
    final b = StringBuffer()
      ..writeln('*Santai Bites delivery – ${o.ref}*')
      ..writeln('Customer: ${o.customerName}')
      ..writeln('Contact: ${o.customerPhone}')
      ..writeln(o.fulfilment.id == 'delivery' ? 'Deliver to: ${o.address}' : 'Pickup at: ${o.pickupLocation}')
      ..writeln('Items: ${o.itemsSummary}')
      ..writeln('Collect: ${Money.format(o.totalSen)} (${o.paymentMethod.label} – ${o.paymentStatus.label})');
    if (o.orderNote.isNotEmpty) b.writeln('Note: ${o.orderNote}');
    return b.toString().trim();
  }
}
