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
import '../../widgets/customer_ui.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Checkout – FR-04, FR-05, FR-06.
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
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _addressFocus = FocusNode();
  Fulfilment? _fulfilment; // starts with the choice in the cart
  PaymentMethod? _payment;
  bool _submitting = false;
  List<String> _problems = const [];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  /// Drops choices that are no longer allowed.
  void _normaliseChoices(BusinessSettings s, Fulfilment inCart) {
    _fulfilment = s.usableFulfilment(inCart);
    final options = _fulfilment == null ? const <PaymentMethod>[] : s.paymentOptionsFor(_fulfilment!);
    if (!options.contains(_payment)) _payment = options.firstOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final shop = context.watch<ShopData>();
    final s = shop.settings;
    final wait = waitingFor(shop);
    if (wait != null) return wait;

    if (cart.isEmpty && !_submitting) {
      return CustomerPage(backLabel: 'Back to cart', backPath: '/cart', children: [
        const PageTitle('Checkout'),
        const CustomerCard(children: [Text('Your cart is empty.')]),
        FilledButton(onPressed: () => context.go('/menu'), child: const Text('See the menu')),
      ]);
    }

    _normaliseChoices(s, cart.fulfilment);
    final f = _fulfilment;
    final totals = OrderTotals.of(cart.lines, deliveryFeeSen: f == null ? 0 : s.feeFor(f));
    final payments = f == null ? const <PaymentMethod>[] : s.paymentOptionsFor(f);

    return Form(
      key: _formKey,
      child: CustomerPage(backLabel: 'Back to cart', backPath: '/cart', children: [
        const PageTitle('Checkout'),
        if (!s.acceptsOrders) BusinessStatusPanel(settings: s),
        CustomerCard(title: 'Delivery method', children: [
          // The cart keeps the choice, so both pages always agree.
          FulfilmentPicker(settings: s, selected: f, onChanged: _submitting ? null : (v) => cart.fulfilment = v),
          if (f == Fulfilment.pickup && s.pickupLocation.isNotEmpty)
            Text('Pick up at ${s.pickupLocation}.', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        ]),
        CustomerCard(title: 'Your details', children: [
          CustomerField(
            label: 'Name',
            controller: _name,
            focusNode: _nameFocus,
            hint: 'Your name',
            validator: Validators.name,
            maxLength: 60,
            autofillHints: const [AutofillHints.name],
            enabled: !_submitting,
          ),
          CustomerField(
            label: 'Phone number',
            controller: _phone,
            focusNode: _phoneFocus,
            hint: '012 345 6789',
            validator: Validators.phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            maxLength: 16,
            enabled: !_submitting,
          ),
          if (f == Fulfilment.delivery)
            CustomerField(
              label: 'Delivery address',
              controller: _address,
              focusNode: _addressFocus,
              hint: 'Hostel, block and room',
              validator: Validators.address,
              tall: true,
              maxLength: 200,
              enabled: !_submitting,
            ),
        ]),
        CustomerCard(title: 'Payment', children: [
          if (payments.isEmpty)
            const Text('No payment method is available. Please message Santai Bites on WhatsApp.')
          else
            for (final m in payments)
              OptionBox(
                title: m.customerLabel,
                subtitle: m != PaymentMethod.duitNow
                    ? 'Pay when you get your food'
                    : s.duitNowDetails.isNotEmpty
                        ? s.duitNowDetails
                        : 'We send the QR on WhatsApp after we accept your order',
                selected: m == _payment,
                onTap: _submitting ? null : () => setState(() => _payment = m),
              ),
        ]),
        CustomerCard(title: 'Your order', children: [
          for (final l in cart.lines) ItemRow(qty: l.qty, name: l.name, totalSen: l.lineTotalSen, note: l.lineNote),
          if (f == Fulfilment.delivery)
            PriceRow('Delivery', totals.deliveryFeeSen == 0 ? 'Free' : Money.format(totals.deliveryFeeSen)),
          const Divider(),
          PriceRow('Total', Money.format(totals.totalSen), total: true),
        ]),
        if (_problems.isNotEmpty)
          NoticeBox(tone: NoticeTone.danger, title: 'Your order was not sent', message: _problems.join('\n')),
        FilledButton(
          onPressed: _submitting || !s.acceptsOrders || f == null || _payment == null ? null : _submit,
          child: Text(_submitting ? 'Sending your order…' : 'Place order'),
        ),
      ]),
    );
  }

  /// Goes to the first field with an error. The messages are next to the fields.
  void _focusFirstError() {
    if (Validators.name(_name.text) != null) {
      _nameFocus.requestFocus();
    } else if (Validators.phone(_phone.text) != null) {
      _phoneFocus.requestFocus();
    } else {
      _addressFocus.requestFocus();
    }
  }

  Future<void> _submit() async {
    setState(() => _problems = const []);
    if (!_formKey.currentState!.validate()) {
      _focusFirstError();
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
