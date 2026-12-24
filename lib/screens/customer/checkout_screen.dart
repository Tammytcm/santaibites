import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_settings.dart';
import '../../models/fulfilment.dart';
import '../../models/payment.dart';
import '../../services/order_repository.dart';
import '../../state/cart_controller.dart';
import '../../state/customer_session.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/order_calculator.dart';
import '../../utils/validators.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Checkout (Figure 23) – FR-04, FR-05, FR-06.
/// Collects only what is needed, shows the full summary before submitting,
/// validates input and prevents duplicate submissions.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  Fulfilment? _fulfilment; // starts with the choice in the cart
  PaymentMethod? _payment;
  bool _submitting = false;
  List<String> _problems = const [];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  /// Picks sensible defaults and drops choices that are no longer allowed.
  void _normaliseChoices(BusinessSettings s, Fulfilment inCart) {
    _fulfilment = inCart;
    if ( !s.fulfilmentEnabled(_fulfilment!)) {
      _fulfilment = s.deliveryEnabled ? Fulfilment.delivery : (s.pickupEnabled ? Fulfilment.pickup : null);
    }
    final options = _fulfilment == null ? const <PaymentMethod>[] : s.paymentOptionsFor(_fulfilment!);
    if (_payment == null || !options.contains(_payment)) {
      _payment = options.isEmpty ? null : options.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final shop = context.watch<ShopData>();
    final s = shop.settings;
    if (shop.loading) return const LoadingView();

    if (cart.isEmpty && !_submitting) {
      return PageBody(children: [
        const PageHeader(eyebrow: 'Order details', title: 'Checkout'),
        EmptyView(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          message: 'Add items from the menu before checking out.',
          action: FilledButton(onPressed: () => context.go('/menu'), child: const Text('Browse menu')),
        ),
      ]);
    }

    _normaliseChoices(s, cart.fulfilment);
    final f = _fulfilment;
    final totals = OrderTotals.of(cart.lines, deliveryFeeSen: f == null ? 0 : s.feeFor(f));
    final paymentOptions = f == null ? const <PaymentMethod>[] : s.paymentOptionsFor(f);

    return PageBody(children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _submitting ? null : () => context.go('/cart'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Back to cart'),
        ),
      ),
      const PageHeader(eyebrow: 'Order details', title: 'Checkout', subtitle: 'Enter accurate details so the team can fulfil your order.'),
      if (!s.acceptsOrders) ...[
        BusinessStatusPanel(settings: s, compact: true),
        gap12,
      ],
      Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionCard(
            title: '1. How would you like to receive it?',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ResponsiveGrid(minItemWidth: 220, spacing: 10, children: [
                ChoiceCard<Fulfilment>(
                  value: Fulfilment.delivery,
                  groupValue: f,
                  enabled: s.deliveryEnabled && !_submitting,
                  icon: Icons.delivery_dining,
                  title: 'Delivery',
                  subtitle: s.deliveryEnabled ? 'Fee ${Money.format(s.deliveryFeeSen)}' : 'Not available now',
                  onChanged: (v) => cart.fulfilment = v,
                ),
                ChoiceCard<Fulfilment>(
                  value: Fulfilment.pickup,
                  groupValue: f,
                  enabled: s.pickupEnabled && !_submitting,
                  icon: Icons.storefront_outlined,
                  title: 'Pick up',
                  subtitle: s.pickupEnabled ? 'No fee' : 'Not available now',
                  onChanged: (v) => cart.fulfilment = v,
                ),
              ]),
              gap8,
              Text(
                f == Fulfilment.pickup
                    ? 'Pickup at: ${s.pickupLocation}'
                    : 'Delivery fee: ${Money.format(s.deliveryFeeSen)} · Areas: ${s.serviceAreas}',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
              ),
            ]),
          ),
          gap12,
          SectionCard(
            title: '2. Customer information',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LabeledField(
                label: 'Full name',
                required: true,
                controller: _name,
                hint: 'Enter your name',
                validator: Validators.name,
                maxLength: 60,
                autofillHints: const [AutofillHints.name],
                textInputAction: TextInputAction.next,
                enabled: !_submitting,
              ),
              LabeledField(
                label: 'Contact number',
                required: true,
                controller: _phone,
                hint: 'e.g. 012 345 6789',
                helper: 'Used only by Santai Bites and the runner for this order.',
                validator: Validators.phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.next,
                maxLength: 16,
                enabled: !_submitting,
              ),
              if (f == Fulfilment.delivery)
                LabeledField(
                  label: 'Delivery address / DPP',
                  required: true,
                  controller: _address,
                  hint: 'Hostel, block and room / delivery landmark',
                  validator: Validators.address,
                  maxLines: 3,
                  maxLength: 200,
                  enabled: !_submitting,
                ),
            ]),
          ),
          gap12,
          SectionCard(
            title: '3. Payment method',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (paymentOptions.isEmpty)
                const NoticeBox(tone: NoticeTone.warning, message: 'No payment method is available for this option. Please choose another option or contact Santai Bites.')
              else
                for (final m in paymentOptions) ...[
                  ChoiceCard<PaymentMethod>(
                    value: m,
                    groupValue: _payment,
                    enabled: !_submitting,
                    title: m.label,
                    subtitle: m == PaymentMethod.duitNow && s.duitNowDetails.isNotEmpty ? s.duitNowDetails : null,
                    onChanged: (v) => setState(() => _payment = v),
                  ),
                  gap8,
                ],
              const Text('No online payment is taken here. Payment is recorded as pending until Santai Bites confirms it.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ]),
          ),
          gap12,
          SectionCard(
            title: '4. Review your order',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final l in cart.lines) ...[
                InfoRow(label: '${l.qty} × ${l.name}', value: Money.format(l.lineTotalSen)),
                if (l.note.isNotEmpty)
                  Text('Note: ${l.lineNote.text}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontStyle: FontStyle.italic)),
              ],
              if (cart.orderNote.trim().isNotEmpty)
                InfoRow(label: 'Order instructions', value: cart.orderNote.trim()),
              const Divider(height: 16),
              InfoRow(label: 'Receive by', value: f?.label ?? '–'),
              InfoRow(label: 'Payment', value: _payment?.label ?? '–'),
              InfoRow(label: 'Subtotal', value: Money.format(totals.subtotalSen)),
              InfoRow(label: 'Delivery fee', value: Money.format(totals.deliveryFeeSen)),
              const Divider(height: 16),
              InfoRow(label: 'Total to pay', value: Money.format(totals.totalSen), bold: true),
              gap8,
              TextButton(onPressed: _submitting ? null : () => context.go('/cart'), child: const Text('Edit items in cart')),
            ]),
          ),
          gap16,
          if (_problems.isNotEmpty) ...[
            NoticeBox(tone: NoticeTone.danger, title: 'Your order was not sent', message: _problems.join('\n')),
            gap12,
          ],
          FilledButton.icon(
            onPressed: _submitting || !s.acceptsOrders || f == null || _payment == null ? null : _submit,
            icon: _submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check),
            label: Text(_submitting ? 'Sending your order…' : 'Place order · ${Money.format(totals.totalSen)}'),
          ),
          gap8,
          const Text('By placing the order you agree that Santai Bites may use your name, number and address only to fulfil this order.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ]),
      ),
    ]);
  }

  Future<void> _submit() async {
    setState(() => _problems = const []);
    if (!_formKey.currentState!.validate()) {
      setState(() => _problems = const ['Please correct the highlighted fields above.']);
      return;
    }
    final cart = context.read<CartController>();
    final shop = context.read<ShopData>();
    final session = context.read<CustomerSession>();
    final repo = context.read<OrderRepository>();
    final details = CheckoutDetails(
      name: _name.text,
      phone: _phone.text,
      fulfilment: _fulfilment!,
      address: _address.text,
      paymentMethod: _payment!,
      orderNote: cart.orderNote,
    );

    final problems = OrderRepository.findProblems(cart: cart.lines, menu: shop.menuById, settings: shop.settings, details: details);
    if (problems.isNotEmpty) {
      setState(() => _problems = problems);
      return;
    }

    setState(() => _submitting = true);
    try {
      final uid = await session.ensureSignedIn();
      final orderId = cart.reserveOrderId(repo.newOrderId);
      final id = await repo.submit(uid: uid, orderId: orderId, cart: cart.lines, settings: shop.settings, details: details);
      // Only now – after the server confirmed the save – do we clear the cart.
      cart.clearAfterOrder();
      if (mounted) context.go('/order/$id/confirmation');
    } on CheckoutProblem catch (e) {
      if (mounted) setState(() { _problems = e.messages; _submitting = false; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _problems = ['${friendlyError(e)} Your cart is still saved – you can try again safely (it will not create a duplicate order).'];
          _submitting = false;
        });
      }
    }
  }
}
