import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';

/// Filter groups for the order list.
enum OrderFilter {
  all('All', []),
  newOrders('New', [OrderStatus.submitted]),
  accepted('Accepted', [OrderStatus.accepted]),
  preparing('Preparing', [OrderStatus.preparing]),
  ready('Ready', [OrderStatus.readyForDelivery, OrderStatus.readyForPickup]),
  out('Out for delivery', [OrderStatus.outForDelivery]),
  completed('Completed', [OrderStatus.delivered, OrderStatus.collected]),
  ended('Rejected / cancelled', [OrderStatus.rejected, OrderStatus.cancelled]);

  const OrderFilter(this.label, this.statuses);
  final String label;
  final List<OrderStatus> statuses;

  bool matches(Order o) => statuses.isEmpty || statuses.contains(o.status);

  static OrderFilter fromQuery(String? q) => switch (q) {
        'submitted' => newOrders,
        'accepted' => accepted,
        'preparing' => preparing,
        'ready' => ready,
        'out_for_delivery' => out,
        'completed' => completed,
        'ended' => ended,
        _ => all,
      };
}

/// Shared search: order reference, customer name or contact number.
bool orderMatchesSearch(Order o, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final digits = Validators.normalisePhone(q);
  return o.ref.toLowerCase().contains(q) ||
      o.refNumber.toString() == q ||
      o.customerName.toLowerCase().contains(q) ||
      (digits.length >= 3 && o.customerPhone.contains(digits)) ||
      o.paymentMethod.label.toLowerCase().contains(q);
}

/// Order management (Figure 10) – FR-11, FR-13, FR-14.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.initialStatus});
  final String? initialStatus;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _search = TextEditingController();
  late OrderFilter _filter = OrderFilter.fromQuery(widget.initialStatus);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView(message: 'Loading orders…');
    if (data.error != null) return ErrorView(message: data.error!);

    final searched = data.orders.where((o) => orderMatchesSearch(o, _search.text)).toList();
    final shown = searched.where(_filter.matches).toList();

    return PageBody(maxWidth: 1000, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Order management', subtitle: 'Review incoming orders and keep customer status up to date.'),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search order, name or phone',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: () => setState(() {
            _search.clear();
            _filter = OrderFilter.all;
          }),
          child: const Text('Reset'),
        ),
      ]),
      gap12,
      FilterPills<OrderFilter>(
        options: OrderFilter.values,
        selected: _filter,
        labelOf: (f) {
          final n = searched.where(f.matches).length;
          return '${f.label} ($n)';
        },
        onSelected: (f) => setState(() => _filter = f),
      ),
      gap8,
      Semantics(
        liveRegion: true,
        child: Text('${shown.length} ${shown.length == 1 ? 'order' : 'orders'} · Status changes sync to the customer page.',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      ),
      gap8,
      if (shown.isEmpty)
        const EmptyView(icon: Icons.inbox_outlined, title: 'No matching orders', message: 'Try another filter or search term.')
      else
        ResponsiveGrid(minItemWidth: 420, children: [
          for (final o in shown)
            OrderCard(order: o, showCustomer: true, openLabel: 'Open order', onOpen: () => context.go('/admin/orders/${o.id}')),
        ]),
    ]);
  }
}
