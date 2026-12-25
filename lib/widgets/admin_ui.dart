import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/line_note.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'badges.dart';
import 'customer_ui.dart';
import 'layout.dart';

/// Building blocks of the admin pages (sizes from the final design, 1024 wide).

const adminStrong = TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen);
const adminSmall = TextStyle(fontSize: 14, color: AppColors.muted);

/// One admin page: 20 px between the blocks, with an optional "Back to …" link.
class AdminPage extends StatelessWidget {
  const AdminPage({super.key, required this.children, this.backLabel, this.onBack});
  final List<Widget> children;
  final String? backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.sizeOf(context).width >= AppSpacing.sidebarFrom ? 28.0 : pagePadding(context);
    final footer = PageFooter.of(context);
    final hasBack = backLabel != null;
    return SingleChildScrollView(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.adminMaxWidth),
          child: Padding(
            // The link is 44 high, but looks smaller.
            padding: EdgeInsets.fromLTRB(pad, hasBack ? pad - 7 : pad, pad, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (hasBack) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: LinkButton(label: backLabel!, bold: true, onPressed: onBack),
                ),
                const SizedBox(height: 13),
              ],
              for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 20), children[i]],
              if (footer != null) ...[
                const SizedBox(height: 32),
                Text(footer, textAlign: TextAlign.center, style: adminSmall),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Page title with something on the right (below it on phones).
class AdminTitle extends StatelessWidget {
  const AdminTitle(this.title, {super.key, this.label, this.trailing});
  final String title;

  /// Small label right after the title.
  final Widget? label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final heading = Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [PageTitle(title), ?label],
        );
        if (trailing == null) return heading;
        if (c.maxWidth < 560) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            heading, const SizedBox(height: 12), trailing!,
          ]);
        }
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [Expanded(child: heading), const SizedBox(width: 12), trailing!]),
        );
      });
}

/// Two parts next to each other on iPad, below each other on small screens.
class AdminColumns extends StatelessWidget {
  const AdminColumns({super.key, required this.left, required this.right, this.leftFlex = 1, this.rightFlex = 1, this.leftWidth});
  final List<Widget> left;
  final List<Widget> right;
  final int leftFlex;
  final int rightFlex;

  /// Fixed width instead of [leftFlex].
  final double? leftWidth;

  static Widget _column(List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 20), children[i]],
      ]);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        if (c.maxWidth < 620) return _column([...left, ...right]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          leftWidth != null
              ? SizedBox(width: leftWidth, child: _column(left))
              : Expanded(flex: leftFlex, child: _column(left)),
          const SizedBox(width: 20),
          Expanded(flex: rightFlex, child: _column(right)),
        ]);
      });
}

/// Cards of the same height: 3 per row on iPad, 2 on small tablets, 1 on phones.
class AdminCardGrid extends StatelessWidget {
  const AdminCardGrid({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) =>
            EqualGrid(columns: c.maxWidth >= 700 ? 3 : (c.maxWidth >= 480 ? 2 : 1), children: children),
      );
}

/// Row of tabs. They go to a second line when there is not enough space.
class AdminTabs<T> extends StatelessWidget {
  const AdminTabs({super.key, required this.options, required this.selected, required this.labelOf, required this.onSelected});
  final List<T> options;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in options)
          PillButton(label: labelOf(o), selected: o == selected, onPressed: () => onSelected(o)),
      ]);
}

/// "Order number, name or phone".
class OrderSearchField extends StatelessWidget {
  const OrderSearchField({super.key, required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Search orders',
        child: TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: 'Order number, name or phone',
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () {
                      controller.clear();
                      onChanged();
                    },
                  ),
          ),
        ),
      );
}

/// Status with the colours of the admin design (rejected and cancelled in red outline).
class AdminStatusLabel extends StatelessWidget {
  const AdminStatusLabel(this.status, {super.key, this.short = false});
  final OrderStatus status;

  /// "Ready" instead of "Ready for delivery" (small cards).
  final bool short;

  @override
  Widget build(BuildContext context) {
    if (status.isEndedEarly) return RedLabel(status.label);
    final ready = status == OrderStatus.readyForDelivery || status == OrderStatus.readyForPickup;
    return StatusLabel(short && ready ? 'Ready' : status.label, OrderStatusBadge.toneOf(status));
  }
}

/// "2 × Potato Spring, NO CHEESE" with the written request below it.
class AdminItemLine extends StatelessWidget {
  const AdminItemLine(this.line, {super.key});
  final OrderLine line;

  @override
  Widget build(BuildContext context) {
    final LineNote note = line.lineNote;
    final name = '${line.qty} × ${line.name}';
    const bold = TextStyle(fontWeight: FontWeight.w600);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (note.choices.isEmpty)
        Text(name)
      else
        Wrap(spacing: 4, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('$name,', style: bold),
          for (final c in note.choices)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(color: AppColors.yellow, borderRadius: BorderRadius.circular(6)),
              child: Text(c.toUpperCase(), style: bold),
            ),
        ]),
      if (note.request.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 3),
          padding: const EdgeInsets.only(left: 8),
          decoration: const BoxDecoration(border: Border(left: BorderSide(color: AppColors.yellow, width: 4))),
          child: Text('“${note.request}”', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        ),
    ]);
  }
}

/// Box that can be switched on and off as a whole.
class SwitchBox extends StatelessWidget {
  const SwitchBox({super.key, required this.title, this.subtitle, required this.value, required this.onChanged, this.checkbox = false});
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Show a tick box instead of a switch.
  final bool checkbox;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: checkbox ? null : value,
        checked: checkbox ? value : null,
        button: true,
        label: subtitle == null ? title : '$title. $subtitle',
        onTap: onChanged == null ? null : () => onChanged!(!value),
        excludeSemantics: true,
        child: Material(
          color: value ? AppColors.sage : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            side: BorderSide(
              color: value ? AppColors.olive : AppColors.line,
              width: value ? 2 : AppSpacing.border,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            onTap: onChanged == null ? null : () => onChanged!(!value),
            child: Container(
              constraints: BoxConstraints(minHeight: subtitle == null ? 52 : 61),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                if (checkbox)
                  Icon(value ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 24, color: value ? AppColors.olive : AppColors.muted)
                else
                  Container(
                    width: 52,
                    height: 30,
                    padding: const EdgeInsets.all(3),
                    alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: value ? AppColors.olive : AppColors.muted, borderRadius: BorderRadius.circular(15)),
                    child: const CircleAvatar(radius: 12, backgroundColor: Colors.white),
                  ),
                SizedBox(width: checkbox ? 10 : 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(title, style: adminStrong.copyWith(height: 1.35)),
                    if (subtitle != null) Text(subtitle!, style: adminSmall.copyWith(height: 1.35)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// Heading that opens and closes the settings below it.
class MoreSection extends StatelessWidget {
  const MoreSection({super.key, required this.title, required this.open, required this.onToggle, required this.children});
  final String title;
  final bool open;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: open,
          label: title,
          onTap: onToggle,
          excludeSemantics: true,
          child: InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
              child: Row(children: [
                Icon(open ? Icons.arrow_drop_down : Icons.arrow_right, color: AppColors.darkGreen),
                const SizedBox(width: 4),
                Expanded(child: Text(title, style: adminStrong)),
              ]),
            ),
          ),
        ),
        // Closed fields stay alive, so their text is kept and checked on save.
        Visibility(
          visible: open,
          maintainState: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final c in children) ...[const SizedBox(height: 12), c],
          ]),
        ),
      ]);
}

/// Sign in and Reset password: one column of 400 in the middle.
class SignInColumn extends StatelessWidget {
  const SignInColumn({super.key, required this.formKey, required this.title, required this.subtitle, required this.children});
  final GlobalKey<FormState> formKey;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: Container(
            // In the middle of the page on iPad, at the top on phones.
            constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).width >= AppSpacing.sidebarFrom ? c.maxHeight : 0),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
              child: Form(
                key: formKey,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  PageTitle(title, centred: true),
                  const SizedBox(height: 4),
                  Text(subtitle, textAlign: TextAlign.center),
                  for (final child in children) ...[const SizedBox(height: 18), child],
                ]),
              ),
            ),
          ),
        ),
        ),
      );
}

/// Shown when the database has no business settings yet (first run).
class SetupNotice extends StatelessWidget {
  const SetupNotice({super.key});

  @override
  Widget build(BuildContext context) => CustomerCard(title: 'Set up the shop first', children: [
        const Text('There are no business settings yet, so customers cannot order.'),
        FilledButton(onPressed: () => context.go('/admin/settings'), child: const Text('Open settings')),
      ]);
}
