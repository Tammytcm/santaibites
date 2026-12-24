import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Space left and right of the page content.
double pagePadding(BuildContext context) => MediaQuery.sizeOf(context).width < 360 ? 14 : 20;

/// Small text at the very bottom of every [PageBody] below it (the prototype
/// notice on the customer site).
class PageFooter extends InheritedWidget {
  const PageFooter({super.key, required this.text, required super.child});
  final String? text;

  static String? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PageFooter>()?.text;

  @override
  bool updateShouldNotify(PageFooter old) => old.text != text;
}

/// Centres page content and limits its width (mobile-first, readable on desktop).
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = AppSpacing.customerMaxWidth, this.top = 20});

  /// Space above the content (customer pages).
  final double top;
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final iPadAdmin = maxWidth > AppSpacing.customerMaxWidth && MediaQuery.sizeOf(context).width >= AppSpacing.sidebarFrom;
    final pad = iPadAdmin ? 28.0 : pagePadding(context);
    final footer = PageFooter.of(context);
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, iPadAdmin ? 28 : top, pad, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ...children,
              if (footer != null) ...[
                const SizedBox(height: 32),
                Text(footer, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Eyebrow + big heading + subtitle, as in every storyboard screen.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.eyebrow, required this.title, this.subtitle, this.trailing});

  final String eyebrow;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow, style: t.labelSmall),
                Semantics(header: true, child: Text(title, style: t.headlineMedium)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: t.bodySmall),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Card with an optional title.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.trailing, required this.child, this.padding = const EdgeInsets.all(16)});

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(title!, style: Theme.of(context).textTheme.titleSmall),
                      ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

enum NoticeTone { info, success, warning, danger }

/// Notice box with an icon (never relies on colour alone).
class NoticeBox extends StatelessWidget {
  const NoticeBox({super.key, required this.message, this.title, this.tone = NoticeTone.info, this.icon, this.action});

  final String message;
  final String? title;
  final NoticeTone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg, defIcon) = switch (tone) {
      NoticeTone.info => (AppColors.sage, AppColors.olive, AppColors.text, Icons.info_outline),
      NoticeTone.success => (AppColors.sage, AppColors.olive, AppColors.darkGreen, Icons.check_circle_outline),
      NoticeTone.warning => (AppColors.lightYellow, AppColors.yellow, AppColors.text, Icons.warning_amber_rounded),
      NoticeTone.danger => (AppColors.card, AppColors.red, AppColors.red, Icons.error_outline),
    };
    final accent = tone == NoticeTone.info ? AppColors.darkGreen : fg;
    // A rounded box may only have one border colour, so the coloured left
    // edge is drawn as a separate bar and clipped to the rounded corners.
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: border),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon ?? defIcon, color: accent, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(title!, style: TextStyle(fontWeight: FontWeight.w600, color: fg, fontSize: 16)),
                      Text(message, style: TextStyle(color: tone == NoticeTone.info ? AppColors.text : fg, fontSize: 16, height: 1.35)),
                      if (action != null) ...[const SizedBox(height: 8), action!],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: tone == NoticeTone.warning ? AppColors.yellow : accent)),
        ],
      ),
    );
  }
}

/// Label + value row used in summaries ("Name ...... Aisyah").
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.bold = false, this.valueColor});

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: TextStyle(color: AppColors.muted, fontSize: bold ? 18 : 16, fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value.isEmpty ? '–' : value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? AppColors.text,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w600,
                fontSize: bold ? 18 : 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps content in a responsive grid: 1 column on phones, 2+ on wider screens.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({super.key, required this.children, this.minItemWidth = 160, this.spacing = 12});

  final List<Widget> children;
  final double minItemWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = (c.maxWidth / minItemWidth).floor().clamp(1, 4);
      final w = (c.maxWidth - spacing * (cols - 1)) / cols;
      return Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: [for (final child in children) SizedBox(width: w, child: child)],
      );
    });
  }
}

const gap4 = SizedBox(height: 4, width: 4);
const gap8 = SizedBox(height: 8, width: 8);
const gap12 = SizedBox(height: 12, width: 12);
const gap16 = SizedBox(height: 16, width: 16);
const gap24 = SizedBox(height: 24, width: 24);
