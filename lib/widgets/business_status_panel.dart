import 'package:material_ui/material_ui.dart';

import '../models/business_settings.dart';
import '../models/business_status.dart';
import '../models/fulfilment.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/opening_hours.dart';
import '../utils/money.dart';
import 'customer_ui.dart';

/// Open / too busy / closed box (FR-03). Always an icon AND words.
class BusinessStatusPanel extends StatelessWidget {
  const BusinessStatusPanel({super.key, required this.settings});
  final BusinessSettings settings;

  /// "Delivery RM2, or pick up for free. Ready in about 15 to 25 minutes."
  static String openText(BusinessSettings s) {
    final fee = s.feeFor(Fulfilment.delivery);
    final delivery = fee == 0 ? 'Free delivery' : 'Delivery ${Money.format(fee)}';
    final ways = s.deliveryEnabled && s.pickupEnabled
        ? '$delivery, or pick up for free.'
        : s.deliveryEnabled
            ? '$delivery.'
            : 'Pick up for free.';
    return s.prepTime.isEmpty ? ways : '$ways Ready in about ${s.prepTime}.';
  }

  /// "We are open until 11 PM", "Too busy right now" or "We are closed".
  static String headlineOf(BusinessSettings s) {
    final closing = s.status == BusinessStatus.open ? OpeningHours.closingTime(s.operatingHours) : null;
    return closing == null ? s.status.headline : '${s.status.headline} until $closing';
  }

  /// The same in one line, for the admin site.
  static String customersSee(BusinessSettings s) =>
      s.status == BusinessStatus.open ? headlineOf(s) : '${s.status.headline}. ${s.status.customerMessage}';

  @override
  Widget build(BuildContext context) {
    final status = settings.status;
    final open = status == BusinessStatus.open;
    final headline = headlineOf(settings);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(AppSpacing.radius)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            switch (status) {
              BusinessStatus.open => const TickCircle(),
              BusinessStatus.paused => const Icon(Icons.pause_circle, size: 28, color: AppColors.text),
              BusinessStatus.closed => const Icon(Icons.do_not_disturb_on, size: 28, color: AppColors.red),
            },
            const SizedBox(width: 10),
            Expanded(
              child: Text(headline,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
            ),
          ]),
          const SizedBox(height: 8),
          Text(open ? openText(settings) : status.customerMessage),
          if (settings.announcement.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(settings.announcement, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }
}
