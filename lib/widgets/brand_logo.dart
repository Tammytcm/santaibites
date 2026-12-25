import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// The round Santai Bites logo.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo.webp',
        width: width,
        height: width * 344 / 332,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      );
}

/// "Santai Bites" in the brand font.
class BrandName extends StatelessWidget {
  const BrandName({super.key, required this.fontSize});
  final double fontSize;

  @override
  Widget build(BuildContext context) => Text('Santai Bites',
      maxLines: 1,
      style: TextStyle(fontFamily: AppTheme.titleFont, fontSize: fontSize, height: 1.1, color: AppColors.darkGreen));
}
