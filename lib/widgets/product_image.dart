import 'package:material_ui/material_ui.dart';

import '../models/menu_category.dart';
import '../theme/app_colors.dart';

/// Shows a product photo from assets/images/menu/ or a web link.
/// If there is no photo (or it fails to load) a plain box is shown instead, so
/// the layout never breaks.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.name,
    required this.category,
    this.imageAsset = '',
    this.imageUrl = '',
    this.size,
    this.aspectRatio,
    this.height,
    this.fill = false,
    this.radius = 8,
    this.greyedOut = false,
    this.smallPlaceholder = false,
  });

  final String name;
  final MenuCategory category;
  final String imageAsset;
  final String imageUrl;

  /// Square size (thumbnails). Use [aspectRatio] for full-width images.
  final double? size;
  final double? aspectRatio;

  /// Full width with this height (cards).
  final double? height;

  /// Always fill the box, also for drinks (small photos).
  final bool fill;
  final double radius;
  final bool greyedOut;

  /// Write "Photo needed" also in a small square (admin menu).
  final bool smallPlaceholder;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => _Placeholder(compact: (size ?? 200) < 100, small: smallPlaceholder);
    // Show the whole cup of a drink; other photos fill the box.
    final fit = category == MenuCategory.drinks && !fill ? BoxFit.contain : BoxFit.cover;

    Widget img;
    if (imageAsset.isNotEmpty) {
      img = Image.asset('assets/images/menu/$imageAsset',
          // The spiral potato is at the right side of its photo.
          alignment: imageAsset == 'potato_spring.jpg' ? const Alignment(1, -0.4) : Alignment.center,
          fit: fit, errorBuilder: (_, _, _) => placeholder());
    } else if (imageUrl.startsWith('https://')) {
      img = Image.network(imageUrl,
          fit: fit,
          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
          errorBuilder: (_, _, _) => placeholder(),
          loadingBuilder: (c, child, p) => p == null ? child : placeholder());
    } else {
      img = placeholder();
    }

    if (greyedOut) {
      img = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0, 0, 0, 0, 0.6, 0,
        ]),
        child: img,
      );
    }

    final clipped = ClipRRect(borderRadius: BorderRadius.circular(radius), child: ColoredBox(color: AppColors.photoBackground, child: img));
    final labelled = Semantics(image: true, label: 'Photo of $name', child: clipped);
    if (size != null) return SizedBox(width: size, height: size, child: labelled);
    if (height != null) return SizedBox(width: double.infinity, height: height, child: labelled);
    return AspectRatio(aspectRatio: aspectRatio ?? 16 / 9, child: labelled);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.compact, required this.small});
  final bool compact;
  final bool small;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.noPhoto,
        child: SizedBox.expand(
          child: compact && !small
              ? null
              : Center(
                  child: Text(small ? 'Photo\nneeded' : 'Photo needed',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: small ? 1.15 : null))),
        ),
      );
}
