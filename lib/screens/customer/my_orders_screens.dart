import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../services/order_repository.dart';
import '../../state/customer_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../widgets/layout.dart';
import '../../widgets/order_widgets.dart';
import '../../widgets/states.dart';
import 'order_tracking_screen.dart';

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

  @override
  Widget build(BuildContext context) {
    if (_error != null) return ErrorView(message: _error!, onRetry: _start);
    if (_stream == null) return const LoadingView(message: 'Loading your orders…');
    return StreamBuilder<List<Order>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) return ErrorView(message: friendlyError(snap.error!), onRetry: _start);
        if (!snap.hasData) return const LoadingView(message: 'Loading your orders…');
        return widget.builder(context, snap.data!);
      },
    );
  }
}

Widget _noOrders(BuildContext context) => EmptyView(
      icon: Icons.receipt_long,
      title: 'No orders yet',
      message: 'Orders you place from this browser will appear here so you can follow their progress.',
      action: FilledButton(onPressed: () => context.go('/menu'), child: const Text('Start an order')),
    );

const _deviceNote = NoticeBox(
  message: 'Your orders are linked to this browser (no account needed). '
      'Using another device, a private window or clearing browser data will hide earlier orders – '
      'keep your order reference and contact Santai Bites on WhatsApp if needed.',
);

/// "My order" tab: shows the latest active order in full (Figure 25).
class MyOrderScreen extends StatelessWidget {
  const MyOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _MyOrdersLoader(builder: (context, orders) {
      if (orders.isEmpty) {
        return PageBody(children: [
          const PageHeader(eyebrow: 'Order tracking', title: 'My order'),
          _noOrders(context),
          _deviceNote,
        ]);
      }
      final current = orders.firstWhere((o) => !o.status.isFinal, orElse: () => orders.first);
      final otherActive = orders.where((o) => !o.status.isFinal && o.id != current.id).length;
      return PageBody(children: [
        PageHeader(
          eyebrow: 'Order tracking',
          title: 'My order',
          subtitle: current.status.isFinal ? 'Your most recent order.' : 'Order updates are entered by the Santai Bites team.',
          trailing: TextButton(onPressed: () => context.go('/orders'), child: Text('All orders (${orders.length})')),
        ),
        if (otherActive > 0) ...[
          NoticeBox(
            message: 'You have $otherActive other active ${otherActive == 1 ? 'order' : 'orders'}.',
            action: OutlinedButton(onPressed: () => context.go('/orders'), child: const Text('See order history')),
          ),
          gap12,
        ],
        OrderTrackingBody(order: current),
      ]);
    });
  }
}

/// Order history (Figure 26).
class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _MyOrdersLoader(builder: (context, orders) {
      return PageBody(children: [
        const PageHeader(eyebrow: 'Your orders', title: 'Order history', subtitle: 'Review current and previous orders.'),
        if (orders.isEmpty)
          _noOrders(context)
        else
          for (final o in orders) ...[
            OrderCard(order: o, onOpen: () => context.go('/order/${o.id}')),
            gap12,
          ],
        if (orders.isNotEmpty)
          FilledButton(onPressed: () => context.go('/menu'), child: const Text('Start a new order')),
        gap16,
        _deviceNote,
        gap8,
        const Text('Times are shown in Malaysian time (MYT).',
            textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ]);
    });
  }
}
