import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../services/order_repository.dart';
import '../../state/customer_session.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/time_format.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/states.dart';

/// Loads this browser's orders (anonymous guest identity).
class _MyOrdersLoader extends StatefulWidget {
  const _MyOrdersLoader({required this.builder});
  final Widget Function(BuildContext, List<Order>) builder;

  @override
  State<_MyOrdersLoader> createState() => _MyOrdersLoaderState();
}

class _MyOrdersLoaderState extends State<_MyOrdersLoader> {
  Stream<List<Order>>? _stream;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final uid = await context.read<CustomerSession>().ensureSignedIn();
      if (!mounted) return;
      setState(() {
        _error = null;
        _stream = context.read<OrderRepository>().watchMyOrders(uid);
      });
    } catch (_) {
      if (mounted) setState(() => _error = context.read<CustomerSession>().error ?? 'Could not start your session.');
    }
  }

  Future<void> _retry() async {
    setState(() {
      _error = null;
      _stream = null;
    });
    await context.read<OrderRepository>().reconnect();
    if (mounted) await _start();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorView(message: _error!, onRetry: _retry);
    if (_stream == null) return const LoadingView(message: 'Loading your orders…');
    return StreamBuilder<List<Order>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return isConnectionError(snap.error!)
              ? SlowView(onRetry: _retry)
              : ErrorView(message: friendlyError(snap.error!), onRetry: _retry);
        }
        if (!snap.hasData) return const LoadingView(message: 'Loading your orders…');
        return widget.builder(context, snap.data!);
      },
    );
  }
}

/// "My order": ongoing orders on top, past orders below. /orders comes here too.
class MyOrderScreen extends StatelessWidget {
  const MyOrderScreen({super.key});

  @override
  Widget build(BuildContext context) => _MyOrdersLoader(builder: (context, orders) {
        final ongoing = orders.where((o) => !o.status.isFinal).toList();
        final past = orders.where((o) => o.status.isFinal).toList();
        return CustomerPage(children: [
          const PageTitle('My order'),
          if (orders.isEmpty) ...[
            const CustomerCard(children: [
              Text('No orders yet.'),
              Text('You only see orders made in this browser.', style: TextStyle(fontSize: 14, color: AppColors.muted)),
            ]),
            FilledButton(onPressed: () => context.go('/menu'), child: const Text('See the menu')),
          ],
          if (ongoing.isNotEmpty) const CardTitle('Ongoing'),
          for (final o in ongoing) _OrderCard(order: o),
          if (past.isNotEmpty)
            Padding(padding: EdgeInsets.only(top: ongoing.isEmpty ? 0 : 8), child: const CardTitle('Past orders')),
          for (final o in past) _OrderCard(order: o),
        ]);
      });
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    const strong = TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.darkGreen);
    final o = order;
    final (timeLabel, time) = orderTime(o);
    return CustomerCard(children: [
      Row(children: [
        Expanded(child: Text(o.ref, style: strong)),
        const SizedBox(width: 8),
        StatusLabel.order(o.status),
      ]),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(o.itemsShort),
        const SizedBox(height: 2),
        Text('${MyTime.orderDay(o.createdAt)}, ${o.fulfilment.label.toLowerCase()}',
            style: const TextStyle(fontSize: 14, color: AppColors.muted)),
      ]),
      if (!o.status.isFinal)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
          child: Row(children: [
            Text(timeLabel),
            const SizedBox(width: 8),
            Expanded(
              child: Text(time,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
            ),
          ]),
        ),
      Row(children: [
        Expanded(child: Text(Money.format(o.totalSen), style: strong)),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
          ),
          onPressed: () => context.go('/order/${o.id}'),
          child: Text('See details', semanticsLabel: 'See details of ${o.ref}'),
        ),
      ]),
    ]);
  }
}
