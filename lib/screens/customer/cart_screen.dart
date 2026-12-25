import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/cart_line.dart';
import '../../models/fulfilment.dart';
import '../../models/menu_category.dart';
import '../../services/order_repository.dart';
import '../../state/cart_controller.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../utils/order_calculator.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import '../../widgets/product_image.dart';

/// Shopping cart – FR-01, FR-04, FR-05.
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
    if (!cart.isEmpty) {
      final wait = waitingFor(shop);
      if (wait != null) return wait;
    }
    final s = shop.settings;
    final menu = shop.menuById;
    final problems = shop.menuLoaded ? OrderRepository.findItemProblems(cart.lines, menu) : const <String>[];
    final fulfilment = s.usableFulfilment(cart.fulfilment);
    final fee = fulfilment == null ? 0 : s.feeFor(fulfilment);
    final totals = OrderTotals.of(cart.lines, deliveryFeeSen: fee);

    return CustomerPage(children: [
      Row(children: [
        const Expanded(child: PageTitle('Your cart')),
        const SizedBox(width: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          onPressed: () => context.go('/menu'),
          child: const Text('Add more food'),
        ),
      ]),
      if (cart.isEmpty)
        const CustomerCard(children: [Text('Your cart is empty.')])
      else ...[
        if (s.exists && !s.acceptsOrders) BusinessStatusPanel(settings: s),
        if (_changes.isNotEmpty)
          NoticeBox(tone: NoticeTone.warning, title: 'Your cart was updated', message: _changes.join('\n')),
        FulfilmentPicker(settings: s, selected: fulfilment, onChanged: (f) => cart.fulfilment = f),
        CustomerCard(
          gap: 0,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            for (final line in cart.lines) ...[
              _CartRow(
                line: line,
                itemMax: menu[line.itemId]?.maxOrderQty ?? OrderLimits.maxQtyPerItem,
                unavailable: shop.menuLoaded && !(menu[line.itemId]?.canOrder ?? false),
              ),
              const Divider(),
            ],
            const SizedBox(height: 14),
            PriceRow('Food', Money.format(totals.subtotalSen)),
            if (fulfilment == Fulfilment.delivery) ...[
              const SizedBox(height: 8),
              PriceRow('Delivery', fee == 0 ? 'Free' : Money.format(fee)),
            ],
            const SizedBox(height: 8),
            PriceRow('Total', Money.format(totals.totalSen), total: true),
          ],
        ),
        CustomerField(
          label: 'Note for the whole order (optional)',
          controller: _note,
          hint: 'Example: please add a fork',
          helper: 'Up to ${CartController.maxOrderNoteLength} letters.',
          tall: true,
          maxLength: CartController.maxOrderNoteLength,
          onChanged: (v) => cart.orderNote = v,
        ),
        if (problems.isNotEmpty)
          NoticeBox(tone: NoticeTone.danger, title: 'Please fix your cart', message: problems.join('\n')),
        FilledButton(
          onPressed: problems.isEmpty && s.acceptsOrders ? () => context.go('/checkout') : null,
          child: const Text('Go to checkout'),
        ),
      ],
    ]);
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.line, required this.itemMax, required this.unavailable});
  final CartLine line;

  /// Largest total of this item over all its lines.
  final int itemMax;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartController>();
    const strong = TextStyle(fontSize: 17, height: 1.25, fontWeight: FontWeight.w600, color: AppColors.darkGreen);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProductImage(
          name: line.name, category: MenuCategory.fromId(line.categoryId),
          imageAsset: line.imageAsset, imageUrl: line.imageUrl, size: 72, radius: 10, fill: true, greyedOut: unavailable,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(line.name, style: strong)),
              const SizedBox(width: 8),
              Text(Money.format(line.lineTotalSen), style: strong),
            ]),
            if (line.note.isNotEmpty) ...[const SizedBox(height: 8), NoteText(line.lineNote, boxed: true)],
            if (unavailable) ...[
              const SizedBox(height: 8),
              const Text('Sold out. Please remove it.', style: TextStyle(color: AppColors.red, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 8),
            Row(children: [
              // At 1, "−" removes the line, the same as "Remove".
              SquareButton(
                  icon: Icons.remove, label: 'Remove one ${line.name}', onPressed: () => cart.setQty(line, line.qty - 1, itemMax: itemMax)),
              Semantics(
                liveRegion: true,
                label: 'Quantity ${line.qty}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text('${line.qty}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
              SquareButton(
                icon: Icons.add,
                label: 'Add one ${line.name}',
                onPressed: line.qty < cart.maxQtyFor(line, itemMax: itemMax)
                    ? () => cart.setQty(line, line.qty + 1, itemMax: itemMax)
                    : null,
              ),
              const Spacer(),
              LinkButton(label: 'Remove', semanticsLabel: 'Remove ${line.name}', onPressed: () => cart.remove(line)),
            ]),
          ]),
        ),
      ]),
    );
  }
}
