import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/payment.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/badges.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Help & information (Figure 27) – FR-04. All details come from the live
/// business settings, so they always match what the operator set.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    if (shop.loading) return const LoadingView();
    final s = shop.settings;
    const muted = TextStyle(color: AppColors.textMuted, height: 1.5);

    return PageBody(children: [
      const PageHeader(eyebrow: 'Customer support', title: 'Help & information', subtitle: 'Answers to common questions about ordering from Santai Bites.'),
      BusinessStatusPanel(settings: s),
      gap12,
      const SectionCard(
        title: 'How to place an order',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('1. Browse the menu and select an available item.', style: muted),
          Text('2. Set the quantity and add any special instructions.', style: muted),
          Text('3. Review the cart, choose delivery or pickup, and enter your details.', style: muted),
          Text('4. Submit your order and keep the order reference (e.g. SB-1025).', style: muted),
          Text('5. Open "My order" to see the status and the current estimate.', style: muted),
        ]),
      ),
      gap12,
      SectionCard(
        title: 'Delivery and pickup',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InfoRow(label: 'Operating hours', value: s.operatingHours),
          InfoRow(label: 'Typical preparation', value: s.prepTime),
          InfoRow(label: 'Delivery', value: s.deliveryEnabled ? 'Available · ${Money.format(s.deliveryFeeSen)}' : 'Not available now'),
          InfoRow(label: 'Delivery areas', value: s.serviceAreas),
          InfoRow(label: 'Self-pickup', value: s.pickupEnabled ? 'Available · free' : 'Not available now'),
          InfoRow(label: 'Pickup location', value: s.pickupLocation),
          gap4,
          const Text('The team confirms timing after reviewing your order. Estimates may change when it is busy – '
              'any delay is shown on your order page.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
        ]),
      ),
      gap12,
      SectionCard(
        title: 'Payment information',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final m in PaymentMethod.values)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(child: Text(m.label)),
                s.paymentEnabled(m)
                    ? const AppBadge(label: 'Available', tone: BadgeTone.success, icon: Icons.check)
                    : const AppBadge(label: 'Not available', tone: BadgeTone.neutral, icon: Icons.close),
              ]),
            ),
          if (s.acceptDuitNow && s.duitNowDetails.isNotEmpty)
            Text(s.duitNowDetails, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          gap4,
          const Text('This website does not take online payments. Payment is recorded as pending until the business confirms receipt.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        ]),
      ),
      gap12,
      SectionCard(
        title: 'Frequently asked questions',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(children: const [
          _Faq('Is my order accepted as soon as I submit it?',
              'No. "Submitted" means we received it. It becomes "Accepted" when the Santai Bites team confirms it. You can see this on My order.'),
          _Faq('How do I know when my food will arrive?',
              'Open My order. The current estimate and any delay message from the team are shown there and update automatically.'),
          _Faq('Can I change or cancel my order?',
              'Please contact Santai Bites on WhatsApp with your order reference as soon as possible. The team can update or cancel it.'),
          _Faq('Why can\'t I see my old orders?',
              'Orders are linked to the browser you used (no account needed). Another device, a private window or clearing browser data will hide them.'),
          _Faq('Why can\'t I place an order right now?',
              'Ordering is only possible while Santai Bites is open. When it is paused or closed you can still browse the menu.'),
          _Faq('Who can see my phone number and address?',
              'Only authorised Santai Bites operators (and the runner delivering your order). Other customers cannot see them.'),
        ]),
      ),
      gap16,
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E7E34)),
        onPressed: s.whatsappNumber.isEmpty
            ? null
            : () => WhatsApp.open(phone: s.whatsappNumber, message: 'Hi Santai Bites, I have a question about ordering.'),
        icon: const Icon(Icons.chat_outlined),
        label: const Text('Contact Santai Bites on WhatsApp'),
      ),
      gap8,
      OutlinedButton(onPressed: () => context.go('/menu'), child: const Text('Browse the menu')),
      gap24,
      Text(
        '${s.businessName} · ${s.location}${s.contactNumber.isNotEmpty ? ' · ${s.contactNumber}' : ''}${s.email.isNotEmpty ? ' · ${s.email}' : ''}',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
      ),
    ]);
  }
}

class _Faq extends StatelessWidget {
  const _Faq(this.q, this.a);
  final String q;
  final String a;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(q, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
        children: [Align(alignment: Alignment.centerLeft, child: Text(a, style: const TextStyle(color: AppColors.textMuted)))],
      );
}
