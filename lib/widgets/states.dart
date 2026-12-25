import 'package:material_ui/material_ui.dart';

import '../state/live_value.dart';
import '../theme/app_colors.dart';
import '../utils/firebase_errors.dart';

/// Loading indicator with text (screen readers announce it).
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Loading…'});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: message,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(width: 32, height: 32, child: CircularProgressIndicator(strokeWidth: 3)),
              const SizedBox(height: 12),
              Text(message, style: const TextStyle(color: AppColors.muted)),
            ]),
          ),
        ),
      );
}

/// Friendly empty state with an optional action.
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppColors.sage, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: AppColors.darkGreen),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      );
}

/// Error state with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry, this.title = 'Something went wrong'});
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
        child: Semantics(
          liveRegion: true,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 40, color: AppColors.red),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ],
          ]),
        ),
      );
}

/// The server does not answer.
class SlowView extends StatelessWidget {
  const SlowView({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) =>
      ErrorView(title: 'The connection is slow', message: 'Please check your internet and try again.', onRetry: onRetry);
}

/// What to show while [source] is not ready, or null when it is.
Widget? waitingFor(LiveSource source, [String message = 'Loading…']) {
  if (source.error != null) {
    return source.error == slowConnection
        ? SlowView(onRetry: source.retry)
        : ErrorView(message: source.error!, onRetry: source.retry);
  }
  if (source.slow) return SlowView(onRetry: source.retry);
  if (source.loading) return LoadingView(message: message);
  return null;
}

/// Shows a short message at the bottom of the screen.
void showMessage(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
      backgroundColor: error ? AppColors.red : AppColors.text,
      duration: Duration(seconds: error ? 6 : 3),
    ));
}
