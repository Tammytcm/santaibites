import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/line_note.dart';
import '../../models/menu_item.dart';
import '../../state/cart_controller.dart';
import '../../state/shop_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/money.dart';
import '../../widgets/badges.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';
import 'add_to_cart.dart';

/// Item details: choices, a written request and the quantity – FR-01, FR-02, FR-05.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.itemId});
  final String itemId;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  int _qty = 1;
  final List<String> _picked = [];
  bool _writing = false;
  bool _choicesFull = false;
  final _request = TextEditingController();

  @override
  void dispose() {
    _request.dispose();
    super.dispose();
  }

  void _toggleChoice(String choice) => setState(() {
        _choicesFull = false;
        if (_picked.remove(choice)) return;
        if (LineNote.canAddChoice(_picked, choice)) {
          _picked.add(choice);
        } else {
          _choicesFull = true;
        }
      });

  void _toggleRequest() => setState(() {
        _writing = !_writing;
        if (!_writing) _request.clear();
      });

  @override
  Widget build(BuildContext context) {
    final shop = context.watch<ShopData>();
    final cart = context.watch<CartController>();
    if (shop.loading) return const LoadingView();
    final item = shop.item(widget.itemId);
    if (item == null) {
      return CustomerPage(backLabel: 'Back to menu', backPath: '/menu', children: [
        EmptyView(
          icon: Icons.search_off,
          title: 'Item not found',
          message: 'This item is no longer on the menu.',
          action: FilledButton(onPressed: () => context.go('/menu'), child: const Text('See the menu')),
        ),
      ]);
    }

    // An operator can change the choices or the stock while this page is open.
    _picked.removeWhere((c) => !item.choices.contains(c));
    final maxQty = (item.maxOrderQty - cart.quantityOf(item.id)).clamp(0, 20);
    if (_qty > maxQty && maxQty > 0) _qty = maxQty;

    return CustomerPage(backLabel: 'Back to menu', backPath: '/menu', children: [
      if (!shop.settings.acceptsOrders) BusinessStatusPanel(settings: shop.settings),
      CustomerCard(gap: 14, children: [
        _Top(item: item),
        const Divider(),
        if (item.description.isNotEmpty) Text(item.description),
        Text('Ingredients: ${item.ingredients.isEmpty ? 'ask Santai Bites' : item.ingredients}',
            style: const TextStyle(fontSize: 14, color: AppColors.muted)),
        if (item.canOrder) ...[
          const Divider(),
          _choices(item),
          const Divider(),
          _quantity(item, maxQty),
        ],
      ]),
      if (item.canOrder)
        FilledButton(
          onPressed: maxQty == 0 ? null : () => _add(item),
          child: Text('Add to cart, ${Money.format(item.priceSen * _qty)}'),
        )
      else
        const SoldOutBox(),
    ]);
  }

  Widget _choices(MenuItem item) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (item.choices.isNotEmpty) ...[
          const Text('Your choice (optional)', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
          const SizedBox(height: 8),
        ],
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in item.choices)
            _ToggleButton(label: c, selected: _picked.contains(c), onPressed: () => _toggleChoice(c)),
          _ToggleButton(
            label: _writing ? 'Remove my request' : '+ Write a request',
            dashed: !_writing,
            onPressed: _toggleRequest,
          ),
        ]),
        if (_choicesFull)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: const Text('You cannot add another choice. Please write it as a request.',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.red)),
            ),
          ),
        if (_writing)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: CustomerField(
              label: 'Your request',
              controller: _request,
              hint: 'Example: put the drink in a separate bag',
              helper: 'Up to ${LineNote.maxRequestLength} letters.',
              tall: true,
              maxLength: LineNote.maxRequestLength,
            ),
          ),
      ]);

  Widget _quantity(MenuItem item, int maxQty) => Column(children: [
        Semantics(
          header: true,
          child: const Text('Quantity',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
        ),
        const SizedBox(height: 10),
        if (maxQty == 0)
          Text('Your cart already has all ${item.maxOrderQty} you can order.', textAlign: TextAlign.center)
        else
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SquareButton(
                icon: Icons.remove, label: 'Remove one', size: 48,
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null),
            Semantics(
              liveRegion: true,
              label: 'Quantity $_qty',
              excludeSemantics: true,
              child: Container(
                constraints: const BoxConstraints(minWidth: 68),
                alignment: Alignment.center,
                child: Text('$_qty', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              ),
            ),
            SquareButton(
                icon: Icons.add, label: 'Add one', size: 48,
                onPressed: _qty < maxQty ? () => setState(() => _qty++) : null),
          ]),
      ]);

  void _add(MenuItem item) {
    // Choices in the order of the menu, so the same choices always make the same line.
    final note = LineNote(choices: item.choices.where(_picked.contains).toList(), request: _request.text);
    if (addToCart(context, item, _qty, note: note)) context.go('/cart');
  }
}

class _Top extends StatelessWidget {
  const _Top({required this.item});
  final MenuItem item;

  @override
  Widget build(BuildContext context) => Row(children: [
        ProductImage(
          name: item.name, category: item.category, imageAsset: item.imageAsset, imageUrl: item.imageUrl,
          size: 118, radius: 10,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Semantics(
              header: true,
              child: Text(item.name, style: Theme.of(context).textTheme.headlineMedium!.copyWith(fontSize: 27, height: 1.15)),
            ),
            const SizedBox(height: 4),
            Text(Money.format(item.priceSen),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
            const SizedBox(height: 4),
            StatusLabel(item.availabilityLabel, item.canOrder ? BadgeTone.success : BadgeTone.danger),
          ]),
        ),
      ]);
}

/// Choice button: dark green when selected, dashed border for "+ Write a request".
class _ToggleButton extends StatelessWidget {
  const _ToggleButton({required this.label, required this.onPressed, this.selected, this.dashed = false});
  final String label;
  final VoidCallback onPressed;

  /// null = not a choice.
  final bool? selected;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: on ? AppColors.darkGreen : (dashed ? Colors.transparent : AppColors.card),
        foregroundColor: on ? Colors.white : AppColors.darkGreen,
        side: dashed ? BorderSide.none : null,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
    return Semantics(
      toggled: selected,
      child: dashed ? CustomPaint(foregroundPainter: const _DashedBorder(), child: button) : button,
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.darkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpacing.border;
    final box = RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(AppSpacing.radiusSm));
    for (final m in (Path()..addRRect(box)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}
