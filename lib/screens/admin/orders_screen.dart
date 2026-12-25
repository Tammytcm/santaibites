import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../models/order_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/admin_orders.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/states.dart';
import 'order_actions.dart';

/// Tabs of the order list. Finished orders are on the Records page.
enum OrderTab {
  all('All', '', []),
  newOrders('New', 'new', [OrderStatus.submitted]),
  accepted('Accepted', 'accepted', [OrderStatus.accepted]),
  preparing('Preparing', 'preparing', [OrderStatus.preparing]),
  ready('Ready', 'ready', [OrderStatus.readyForDelivery, OrderStatus.readyForPickup]),
  out('Out for delivery', 'out_for_delivery', [OrderStatus.outForDelivery]);

  const OrderTab(this.label, this.query, this.statuses);
  final String label;

  /// Used in the link /admin/orders?status=…
  final String query;
  final List<OrderStatus> statuses;

  bool matches(Order o) => this == all ? !o.status.isFinal : statuses.contains(o.status);

  static OrderTab fromQuery(String? q) => values.firstWhere((t) => t.query == q, orElse: () => all);
}

/// Orders to work on, oldest first – FR-11, FR-13, FR-14.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key, this.initialStatus});
  final String? initialStatus;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final _search = TextEditingController();
  late OrderTab _tab = OrderTab.fromQuery(widget.initialStatus);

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
    final found = data.active.where((o) => AdminOrders.matches(o, _search.text)).toList();
    final shown = AdminOrders.oldestFirst(found.where(_tab.matches));
    final search = OrderSearchField(controller: _search, onChanged: () => setState(() {}));

    return AdminPage(children: [
      AdminTitle('Orders', trailing: MediaQuery.sizeOf(context).width >= 620 ? SizedBox(width: 300, child: search) : search),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4.5),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.line, width: AppSpacing.border),
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        child: Row(children: [
          Expanded(child: Text(AdminOrders.todayText(data.orders))),
          const SizedBox(width: 8),
          LinkButton(label: 'See records', bold: true, onPressed: () => context.go('/admin/records')),
        ]),
      ),
      AdminTabs<OrderTab>(
        options: OrderTab.values,
        selected: _tab,
        labelOf: (t) => '${t.label} ${found.where(t.matches).length}',
        onSelected: (t) => setState(() => _tab = t),
      ),
      const Text('Oldest order first', style: adminSmall),
      if (shown.isEmpty)
        const CustomerCard(children: [Text('No orders here.')])
      else
        AdminCardGrid(children: [for (final o in shown) AdminOrderCard(key: ValueKey(o.id), order: o)]),
    ]);
  }
}
