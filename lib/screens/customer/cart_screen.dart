import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/cart_line.dart';
import '../../models/menu_category.dart';
import '../../state/cart_controller.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../utils/order_calculator.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Shopping cart (Figure 22) – FR-01, FR-04, FR-05.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final TextEditingController _note;
  List<String> _changes = const [];

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: context.read<CartController>().orderNote);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keep prices in the cart equal to the live menu, and tell the customer.
    final shop = context.watch<ShopData>();
    if (!shop.menuLoaded) return;
    final menu = shop.menuById;
    // Run after this frame: changing the cart during a build is not allowed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notes = context.read<CartController>().syncWithMenu(menu);
      if (notes.isNotEmpty) setState(() => _changes = notes);
    });
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final shop = context.watch<ShopData>();
    final s = shop.settings;

    if (cart.isEmpty) {
      return PageBody(children: [
        const PageHeader(eyebrow: 'Your order', title: 'Your shopping cart'),
        EmptyView(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          message: 'Browse the menu and choose something tasty.',
          action: FilledButton(onPressed: () => context.go('/menu'), child: const Text('Browse menu')),
        ),
      ]);
    }

    final menu = shop.menuById;
    final problems = <String>[];
    for (final l in cart.lines) {
      final m = menu[l.itemId];
      if (shop.menuLoaded && (m == null || !m.canOrder)) problems.add('${l.name} is sold out or unavailable – please remove it.');
      if (m != null && m.stock != null && l.qty > m.stock! && m.canOrder) {
        problems.add('Only ${m.stock} × ${m.name} left – please reduce the quantity.');
      }
    }
    final fee = s.deliveryEnabled ? s.deliveryFeeSen : 0;
    final totals = OrderTotals.of(cart.lines, deliveryFeeSen: fee);
    final canCheckout = problems.isEmpty && s.acceptsOrders;

    return PageBody(children: [
      const PageHeader(eyebrow: 'Your order', title: 'Your shopping cart', subtitle: 'Check quantities and instructions before checkout.'),
      if (_changes.isNotEmpty) ...[
        NoticeBox(tone: NoticeTone.warning, title: 'Your cart was updated', message: _changes.join('\n')),
        gap12,
      ],
      if (!s.acceptsOrders) ...[
        BusinessStatusPanel(settings: s, compact: true),
        gap12,
      ],
      SectionCard(
        title: 'Selected items (${cart.itemCount})',
        trailing: TextButton.icon(onPressed: () => context.go('/menu'), icon: const Icon(Icons.add, size: 18), label: const Text('Add more')),
        child: Column(children: [
          for (var i = 0; i < cart.lines.length; i++) ...[
            if (i > 0) const Divider(height: 20),
            _CartRow(line: cart.lines[i], maxQty: menu[cart.lines[i].itemId]?.maxOrderQty ?? OrderLimits.maxQtyPerItem,
                unavailable: shop.menuLoaded && !(menu[cart.lines[i].itemId]?.canOrder ?? false)),
          ],
        ]),
      ),
      gap12,
      SectionCard(
        title: 'Order instructions',
        child: LabeledField(
          label: 'Message for the kitchen (optional)',
          controller: _note,
          hint: 'E.g. please pack sauces separately',
          maxLines: 3,
          maxLength: 300,
          onChanged: (v) => cart.orderNote = v,
        ),
      ),
      gap12,
      SectionCard(
        title: 'Estimated total',
        child: Column(children: [
          InfoRow(label: 'Subtotal', value: Money.format(totals.subtotalSen)),
          InfoRow(label: 'Delivery fee (delivery only)', value: s.deliveryEnabled ? Money.format(fee) : 'Not available'),
          const Divider(height: 16),
          InfoRow(label: 'Estimated total (with delivery)', value: Money.format(totals.totalSen), bold: true),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Choose delivery or self-pickup (no fee) at checkout.', style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          ),
        ]),
      ),
      gap16,
      if (problems.isNotEmpty) ...[
        NoticeBox(tone: NoticeTone.danger, title: 'Please fix your cart', message: problems.join('\n')),
        gap12,
      ],
      FilledButton.icon(
        onPressed: canCheckout ? () => context.go('/checkout') : null,
        icon: const Icon(Icons.arrow_forward),
        label: const Text('Proceed to checkout'),
      ),
      if (!s.acceptsOrders)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Checkout opens when Santai Bites is accepting orders.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
        ),
    ]);
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.line, required this.maxQty, required this.unavailable});
  final CartLine line;
  final int maxQty;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartController>();
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ProductImage(
        name: line.name, category: MenuCategory.fromId(line.categoryId),
        imageAsset: line.imageAsset, imageUrl: line.imageUrl, size: 60, greyedOut: unavailable,
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(line.name, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text('${Money.format(line.unitPriceSen)} each', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          if (line.note.isNotEmpty)
            Text('Note: ${line.note}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, fontStyle: FontStyle.italic)),
          if (unavailable)
            const Text('Sold out – remove to continue', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 12.5)),
          const SizedBox(height: 6),
          Wrap(spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
            QuantityStepper(
              value: line.qty,
              max: maxQty < 1 ? line.qty : maxQty,
              itemName: line.name,
              onChanged: (v) => cart.setQty(line.itemId, v, max: maxQty < 1 ? line.qty : maxQty),
            ),
            Text(Money.format(line.lineTotalSen), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
            TextButton(
              onPressed: () {
                cart.remove(line.itemId);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text('${line.name} removed from your cart.')));
              },
              child: Text('Remove', semanticsLabel: 'Remove ${line.name}'),
            ),
          ]),
        ]),
      ),
    ]);
  }
}
