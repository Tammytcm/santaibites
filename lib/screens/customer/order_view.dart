import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../services/order_repository.dart';
import '../../state/customer_session.dart';
import '../../utils/firebase_errors.dart';
import '../../widgets/states.dart';

/// Loads one order for the customer (signing in as guest first) and keeps it
/// updated in real time. Shows friendly states for loading / not found.
class CustomerOrderLoader extends StatefulWidget {
  const CustomerOrderLoader({super.key, required this.orderId, required this.builder});
  final String orderId;
  final Widget Function(BuildContext, Order) builder;

  @override
  State<CustomerOrderLoader> createState() => _CustomerOrderLoaderState();
}

class _CustomerOrderLoaderState extends State<CustomerOrderLoader> {
  Stream<Order?>? _stream;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant CustomerOrderLoader old) {
    super.didUpdateWidget(old);
    if (old.orderId != widget.orderId) _start();
  }

  Future<void> _start() async {
    try {
      await context.read<CustomerSession>().ensureSignedIn();
      if (!mounted) return;
      setState(() {
        _error = null;
        _stream = context.read<OrderRepository>().watchOrder(widget.orderId);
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
    if (_stream == null) return const LoadingView(message: 'Loading your order…');
    return StreamBuilder<Order?>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          final e = snap.error!;
          if (isConnectionError(e)) return SlowView(onRetry: _retry);
          final denied = e is FirebaseException && e.code == 'permission-denied';
          return ErrorView(
            title: denied ? 'Order not available on this device' : 'Could not load the order',
            message: denied
                ? 'Orders can only be viewed in the browser they were placed from. '
                    'If you changed device or cleared your browser data, contact Santai Bites on WhatsApp with your order reference.'
                : 'Please check your connection and try again.',
            onRetry: _retry,
          );
        }
        if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading your order…');
        }
        final order = snap.data;
        if (order == null) {
          return const EmptyView(
            icon: Icons.search_off,
            title: 'Order not found',
            message: 'We could not find this order. Please check the link, or contact Santai Bites on WhatsApp.',
          );
        }
        return widget.builder(context, order);
      },
    );
  }
}
