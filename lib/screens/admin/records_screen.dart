import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../models/payment.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/csv_builder.dart';
import '../../utils/file_download.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../widgets/badges.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';
import 'orders_screen.dart';

enum _PayFilter { all, pending, paid, cancelled }

/// Payment & order records (Figure 16) – FR-12, FR-14 (Should Have).
/// Records payment status only; no money is processed here.
class RecordsScreen extends StatefulWidget {
  const RecordsScreen({super.key});

  @override
  State<RecordsScreen> createState() => _RecordsScreenState();
}

class _RecordsScreenState extends State<RecordsScreen> {
  final _search = TextEditingController();
  _PayFilter _filter = _PayFilter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _match(Order o) => switch (_filter) {
        _PayFilter.all => true,
        _PayFilter.pending => o.paymentStatus == PaymentStatus.pending && !o.status.isEndedEarly,
        _PayFilter.paid => o.paymentStatus == PaymentStatus.paid,
        _PayFilter.cancelled => o.status.isEndedEarly,
      };

  Future<void> _export(List<Order> orders) async {
    try {
      final name = 'santai_bites_orders_${MyTime.iso(DateTime.now()).replaceAll(RegExp(r'[^0-9]'), '')}.csv';
      await downloadTextFile(name, CsvBuilder.build(orders));
      if (mounted) showMessage(context, 'Exported ${orders.length} orders to $name. Store it securely – it contains customer details.');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView();
    final shown = data.orders.where((o) => orderMatchesSearch(o, _search.text) && _match(o)).toList();

    return PageBody(maxWidth: 1000, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Payment & order records', subtitle: 'Review previous, completed and cancelled orders.'),
      ResponsiveGrid(minItemWidth: 170, children: [
        StatTile(label: 'Orders in records', value: '${data.orders.length}', onTap: () => setState(() => _filter = _PayFilter.all)),
        StatTile(label: 'Paid orders', value: '${data.paid.length}', onTap: () => setState(() => _filter = _PayFilter.paid)),
        StatTile(label: 'Payment pending', value: '${data.paymentPending.length}', onTap: () => setState(() => _filter = _PayFilter.pending)),
        StatTile(label: 'Cancelled / rejected', value: '${data.cancelledOrRejected.length}', onTap: () => setState(() => _filter = _PayFilter.cancelled)),
      ]),
      gap16,
      Row(children: [
        Expanded(child: Text('Order records', style: Theme.of(context).textTheme.titleMedium)),
        OutlinedButton.icon(
          onPressed: shown.isEmpty ? null : () => _export(shown),
          icon: const Icon(Icons.download, size: 18),
          label: Text('Export CSV (${shown.length})'),
        ),
      ]),
      gap8,
      Row(children: [
        Expanded(
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Search order, customer, phone or payment', prefixIcon: Icon(Icons.search)),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => setState(() { _search.clear(); _filter = _PayFilter.all; }), child: const Text('Reset')),
      ]),
      gap8,
      FilterPills<_PayFilter>(
        options: _PayFilter.values,
        selected: _filter,
        labelOf: (f) => switch (f) {
          _PayFilter.all => 'All',
          _PayFilter.pending => 'Payment pending',
          _PayFilter.paid => 'Paid',
          _PayFilter.cancelled => 'Cancelled / rejected',
        },
        onSelected: (f) => setState(() => _filter = f),
      ),
      gap8,
      Text('Showing the latest ${data.orders.length} orders. Times in MYT.', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
      gap8,
      if (shown.isEmpty)
        const EmptyView(icon: Icons.inbox_outlined, title: 'No matching records', message: 'Try another filter or search term.')
      else
        ResponsiveGrid(minItemWidth: 420, children: [for (final o in shown) _RecordCard(order: o)]),
    ]);
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final paid = o.paymentStatus == PaymentStatus.paid;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(o.ref, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                Text('${o.customerName} · ${MyTime.friendly(o.createdAt)}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ]),
            ),
            OrderStatusBadge(o.status),
          ]),
          InfoRow(label: 'Payment method', value: o.paymentMethod.label),
          Row(children: [
            const Expanded(child: Text('Payment status', style: TextStyle(color: AppColors.textMuted))),
            PaymentStatusBadge(o.paymentStatus),
          ]),
          const Divider(height: 20),
          Row(children: [
            Expanded(child: Text(Money.format(o.totalSen), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800))),
            OutlinedButton(onPressed: () => context.go('/admin/orders/${o.id}'), child: const Text('Details')),
            const SizedBox(width: 8),
            if (!o.status.isEndedEarly)
              OutlinedButton(
                style: OutlinedButton.styleFrom(backgroundColor: paid ? AppColors.surface : AppColors.successBg),
                onPressed: () async {
                  final ok = await confirmAction(context,
                      title: paid ? 'Undo payment for ${o.ref}?' : 'Mark ${o.ref} as paid?',
                      message: paid ? 'The payment will show as pending again.' : 'Confirm ${Money.format(o.totalSen)} was received.',
                      confirmLabel: paid ? 'Mark pending' : 'Mark paid');
                  if (!ok || !context.mounted) return;
                  try {
                    await context.read<AdminData>().repo.updateOrderInfo(o.id, paymentStatus: paid ? PaymentStatus.pending : PaymentStatus.paid);
                    if (context.mounted) showMessage(context, paid ? 'Marked as pending.' : 'Marked as paid.');
                  } catch (e) {
                    if (context.mounted) showMessage(context, friendlyError(e), error: true);
                  }
                },
                child: Text(paid ? 'Undo paid' : 'Mark paid'),
              ),
          ]),
        ]),
      ),
    );
  }
}
