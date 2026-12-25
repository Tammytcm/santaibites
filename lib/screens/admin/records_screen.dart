import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/order.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/admin_orders.dart';
import '../../utils/csv_builder.dart';
import '../../utils/file_download.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/states.dart';

/// Finished, cancelled and rejected orders – FR-12, FR-14.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  static const _days = [1, 7, 30, 90];
  final _search = TextEditingController();
  int _range = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _download(List<Order> orders) async {
    try {
      final stamp = MyTime.iso(DateTime.now()).replaceAll(RegExp(r'[^0-9]'), '');
      await downloadTextFile('santai_bites_orders_$stamp.csv', CsvBuilder.build(orders));
      if (mounted) showMessage(context, 'Downloaded ${orders.length} orders. The file has customer details, so keep it safe.');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView();
    if (data.error != null) return ErrorView(message: data.error!);
    // Newest first, as they are loaded.
    final shown = data.orders
        .where((o) => o.status.isFinal && AdminOrders.placedWithin(o, _range) && AdminOrders.matches(o, _search.text))
        .toList();
    final sum = RecordsSummary.of(shown);
    final search = OrderSearchField(controller: _search, onChanged: () => setState(() {}));

    return AdminPage(children: [
      AdminTitle('Records',
          trailing: OutlinedButton(
            style: bigOutlined,
            onPressed: shown.isEmpty ? null : () => _download(shown),
            child: const Text('Download this list'),
          )),
      LayoutBuilder(builder: (context, c) {
        final tabs = AdminTabs<int>(
          options: _days,
          selected: _range,
          labelOf: (d) => d == 1 ? 'Today' : 'Last $d days',
          onSelected: (d) => setState(() => _range = d),
        );
        return c.maxWidth < 720
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tabs, const SizedBox(height: 12), search])
            : Row(children: [Expanded(child: tabs), const SizedBox(width: 12), SizedBox(width: 280, child: search)]);
      }),
      if (data.orders.length >= AppConfig.adminOrderLimit)
        const Text('This page can show only the newest ${AppConfig.adminOrderLimit} orders. Older orders are not counted here.',
            style: adminSmall),
      EqualGrid(columns: MediaQuery.sizeOf(context).width < 480 ? 1 : 3, children: [
        _Total('${sum.finished}', 'orders finished'),
        _Total(Money.format(sum.earnedSen), 'total earned'),
        _Total('${sum.itemsSold}', 'items sold'),
      ]),
      AdminColumns(leftFlex: 19, rightFlex: 10, left: [
        CustomerCard(title: 'Orders', children: [
          if (shown.isEmpty) const Text('No orders here.'),
          for (final (i, o) in shown.indexed) ...[if (i > 0) const Divider(), _Row(order: o)],
        ]),
      ], right: [
        CustomerCard(title: 'Items sold', children: [
          if (sum.items.isEmpty) const Text('No items sold.'),
          for (final (name, qty) in sum.items) PriceRow(name, '$qty'),
        ]),
      ]),
    ]);
  }
}

class _Total extends StatelessWidget {
  const _Total(this.value, this.label);
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(AppSpacing.radius)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: adminStrong.copyWith(fontSize: 34, height: 1.1)),
            Text(label),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 10, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(o.ref, style: adminStrong.copyWith(fontSize: 17)),
            AdminStatusLabel(o.status),
          ]),
          const SizedBox(height: 2),
          Text('${o.customerName}, ${MyTime.short(o.createdAt)}'),
          const SizedBox(height: 2),
          Text([for (final l in o.lines) '${l.qty} × ${l.name}'].join(', '), style: adminSmall),
        ]),
      ),
      const SizedBox(width: 16),
      Text(Money.format(o.totalSen), style: adminStrong.copyWith(fontSize: 19)),
      const SizedBox(width: 16),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44), padding: const EdgeInsets.symmetric(horizontal: 18)),
        onPressed: () => context.go('/admin/orders/${o.id}'),
        child: Text('Open', semanticsLabel: 'Open ${o.ref}'),
      ),
    ]);
  }
}
