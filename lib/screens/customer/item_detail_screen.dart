import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/line_note.dart';
import '../../state/cart_controller.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Product details (Figure 21) – FR-01, FR-02, FR-05.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  int _qty = 1;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    final cart = context.watch<CartController>();
    if (shop.loading) return const LoadingView();
    final item = shop.item(widget.itemId);
    final back = Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () => context.go('/menu'),
        icon: const Icon(Icons.arrow_back, size: 18),
        label: const Text('Back to menu'),
      ),
    );
    if (item == null) {
      return PageBody(children: [
        back,
        EmptyView(
          icon: Icons.search_off,
          title: 'Item not found',
          message: 'This item is no longer on the menu.',
          action: FilledButton(onPressed: () => context.go('/menu'), child: const Text('See the menu')),
        ),
      ]);
    }

    final inCart = cart.quantityOf(item.id);
    final maxQty = (item.maxOrderQty - inCart).clamp(0, 20);
    if (_qty > maxQty && maxQty > 0) _qty = maxQty;
    final canAdd = item.canOrder && maxQty > 0;

    return PageBody(children: [
      back,
      gap8,
      // Full width on phones; capped on wide screens so the photo does not
      // push the price and "Add to cart" below the fold.
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ProductImage(
            name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
            aspectRatio: 16 / 9, radius: 12, greyedOut: !item.canOrder,
          ),
        ),
      ),
      gap16,
      Text(item.category.label, style: Theme.of(context).textTheme.labelSmall),
      gap4,
      Semantics(
        header: true,
        child: Text(item.name, style: Theme.of(context).textTheme.headlineMedium),
      ),
      Text(Money.format(item.priceSen), style: const TextStyle(color: AppColors.darkGreen, fontSize: 18, fontWeight: FontWeight.w600)),
      if (item.description.isNotEmpty) ...[gap8, Text(item.description)],
      gap8,
      Text('Ingredients: ${item.ingredients.isEmpty ? 'ask Santai Bites' : item.ingredients}',
          style: const TextStyle(color: AppColors.muted)),
      gap8,
      Align(
        alignment: Alignment.centerLeft,
        child: item.canOrder
            ? AppBadge(
                label: item.stock != null && item.stock! <= 5 ? 'Available to order · only ${item.stock} left' : 'Available to order',
                tone: BadgeTone.success, icon: Icons.check)
            : const AppBadge(label: 'Sold out – cannot be ordered right now', tone: BadgeTone.danger, icon: Icons.block),
      ),
      gap16,
      if (!shop.settings.acceptsOrders) ...[
        NoticeBox(
          tone: NoticeTone.warning,
          message: 'Santai Bites is ${shop.settings.status.label.toLowerCase()} right now. '
              'You can add items to your cart, but you can only place the order when ordering is open.',
        ),
        gap16,
      ],
      if (item.canOrder) ...[
        LabeledField(
          label: 'Special instructions (optional)',
          controller: _note,
          hint: 'E.g. sambal on the side, less spicy',
          helper: 'Requests depend on preparation availability.',
          maxLines: 2,
          maxLength: LineNote.maxRequestLength,
        ),
        SectionCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w600)),
            gap8,
            if (maxQty == 0)
              Text('You already have the maximum ($inCart) of this item in your cart.',
                  style: const TextStyle(color: AppColors.muted))
            else
              Row(children: [
                QuantityStepper(value: _qty, max: maxQty, itemName: item.name, onChanged: (v) => setState(() => _qty = v)),
                const Spacer(),
                if (inCart > 0) Text('$inCart already in cart', style: const TextStyle(color: AppColors.muted, fontSize: 14)),
              ]),
            const Divider(height: 24),
            InfoRow(label: 'Item subtotal', value: Money.format(item.priceSen * (maxQty == 0 ? 0 : _qty)), bold: true),
            gap12,
            FilledButton.icon(
              onPressed: canAdd ? () => _add(context) : null,
              icon: const Icon(Icons.add_shopping_cart),
              label: Text('Add to cart · ${Money.format(item.priceSen * _qty)}'),
            ),
          ]),
        ),
      ] else
        FilledButton(onPressed: () => context.go('/menu'), child: const Text('Choose another item')),
    ]);
  }

  void _add(BuildContext context) {
    final shop = context.read<ShopData>();
    final item = shop.item(widget.itemId)!;
    final result = context.read<CartController>().add(item, _qty, note: LineNote(request: _note.text));
    switch (result) {
      case AddResult.added:
      case AddResult.limitReached:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(result == AddResult.added
                ? '$_qty × ${item.name} added to your cart.'
                : 'Added – quantity limited to ${item.maxOrderQty} for ${item.name}.'),
            persist: false,
            action: SnackBarAction(label: 'View cart', onPressed: () => context.go('/cart')),
          ));
        context.go('/menu');
      case AddResult.nothingAdded:
        showMessage(context, 'Your cart already has the maximum of ${item.name}.', error: true);
      case AddResult.tooManyLines:
        showMessage(context, 'Your cart already has the maximum number of different lines. '
            'Increase quantities in the cart instead.', error: true);
      case AddResult.unavailable:
        showMessage(context, '${item.name} is sold out.', error: true);
    }
  }
}
