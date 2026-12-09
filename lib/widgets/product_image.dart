import 'package:material_ui/material_ui.dart';

import '../models/menu_category.dart';
import '../theme/app_colors.dart';

/// Shows a product photo from assets/images/menu/ or a web link.
/// If there is no photo (or it fails to load) a warm placeholder with the
/// category icon is drawn instead, so the layout never breaks.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.name,
    required this.category,
    this.imageAsset = '',
    this.imageUrl = '',
    this.size,
    this.aspectRatio,
    this.radius = 8,
    this.greyedOut = false,
  });

  final String name;
  final MenuCategory category;
  final String imageAsset;
  final String imageUrl;

  /// Square size (thumbnails). Use [aspectRatio] for full-width images.
  final double? size;
  final double? aspectRatio;
  final double radius;
  final bool greyedOut;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => _Placeholder(category: category, compact: (size ?? 200) < 100);

    Widget img;
    if (imageAsset.isNotEmpty) {
      img = Image.asset('assets/images/menu/$imageAsset',
          fit: BoxFit.cover, errorBuilder: (_, _, _) => placeholder());
    } else if (imageUrl.startsWith('https://')) {
      img = Image.network(imageUrl,
          fit: BoxFit.cover,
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

    final clipped = ClipRRect(borderRadius: BorderRadius.circular(radius), child: img);
    final labelled = Semantics(image: true, label: 'Photo of $name', child: clipped);
    if (size != null) return SizedBox(width: size, height: size, child: labelled);
    return AspectRatio(aspectRatio: aspectRatio ?? 16 / 9, child: labelled);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.category, required this.compact});
  final MenuCategory category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colours = switch (category) {
      MenuCategory.lokching => const [Color(0xFFF7B48A), Color(0xFFE05A2B)],
      MenuCategory.potato => const [Color(0xFFFFD98A), Color(0xFFE8963A)],
      MenuCategory.drinks => const [Color(0xFFBFE8C9), Color(0xFF4FAE78)],
    };
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colours, begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(category.icon, color: Colors.white, size: compact ? 30 : 56),
          if (!compact) ...[
            const SizedBox(height: 6),
            Text(category.label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ]),
      ),
    );
  }
}

/// Fallback colour used behind images.
const imageBackground = AppColors.cream;
