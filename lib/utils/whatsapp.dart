import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';
import '../models/payment.dart';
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

  /// Operator -> customer.
  static String toCustomer(Order o) => 'Hi ${o.customerName}, this is Santai Bites about your order ${o.ref}.';

  /// What the runner has to collect.
  static String runnerPayment(Order o) {
    final paid = o.paymentStatus == PaymentStatus.paid;
    if (o.paymentMethod == PaymentMethod.duitNow) {
      return paid ? 'Already paid by DuitNow QR' : 'DuitNow not paid yet: ${Money.format(o.totalSen)}';
    }
    return paid ? 'Already paid' : 'Collect ${Money.format(o.totalSen)} cash';
  }

  /// The lines between the order number and the payment, also shown in the pop-up.
  static List<String> runnerDetails(Order o) => [
        '${o.customerName}, ${Validators.displayPhone(o.customerPhone)}',
        'Deliver to ${o.address}',
        for (final l in o.lines)
          [
            '${l.qty} × ${l.name}',
            ...l.lineNote.choices.map((c) => c.toUpperCase()),
            if (l.lineNote.request.isNotEmpty) '“${l.lineNote.request}”',
          ].join(', '),
        if (o.orderNote.isNotEmpty) 'Note: ${o.orderNote}',
      ];

  /// Operator -> runner. Only the information needed for delivery.
  static String runnerMessage(Order o) => ['Order ${o.ref}', ...runnerDetails(o), runnerPayment(o)].join('\n');
}
