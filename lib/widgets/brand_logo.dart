import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Santai Bites logo: orange circle with a skewer icon + wordmark.
/// (Drawn in code. To use the real logo image, replace the CircleAvatar with
/// Image.asset('assets/images/logo.png').)
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.tagline = 'SKEWERS · POTATO · DRINKS', this.compact = false});

  final String tagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Santai Bites home',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const Icon(Icons.kebab_dining, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('santai bites',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.primary, height: 1.0)),
              if (!compact) ...[
                const SizedBox(height: 3),
                Text(tagline.toUpperCase(),
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: AppColors.textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
