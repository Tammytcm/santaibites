import 'package:material_ui/material_ui.dart';

import '../models/business_settings.dart';
import '../models/business_status.dart';
import '../theme/app_colors.dart';

/// "We are open / Ordering paused / We are closed" box (FR-03).
/// Always shows an icon + words, not only a coloured dot.
class BusinessStatusPanel extends StatelessWidget {
  const BusinessStatusPanel({super.key, required this.settings, this.compact = false});
  final BusinessSettings settings;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = settings.status;
    final (colour, icon) = switch (s) {
      BusinessStatus.open => (AppColors.success, Icons.check_circle),
      BusinessStatus.paused => (AppColors.warning, Icons.pause_circle),
      BusinessStatus.closed => (AppColors.danger, Icons.do_not_disturb_on),
    };
    final detail = s == BusinessStatus.open
        ? 'Taking orders now${settings.prepTime.isNotEmpty ? ' · Typical prep ${settings.prepTime}' : ''}'
        : s.customerMessage;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderWarm),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: colour, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.headline, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textDark)),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
              if (!compact && settings.operatingHours.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text('Operating hours: ${settings.operatingHours}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ),
                ]),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
