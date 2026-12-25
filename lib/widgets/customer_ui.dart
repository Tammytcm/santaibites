import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/business_settings.dart';
import '../models/fulfilment.dart';
import '../models/line_note.dart';
import '../models/order.dart';
import '../models/order_status.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/money.dart';
import '../utils/time_format.dart';
import 'badges.dart';
import 'layout.dart';

/// Building blocks of the customer pages (sizes from the final design, 390 wide).

const _small = TextStyle(fontSize: 14, color: AppColors.muted);
const _strong = TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkGreen);

/// One customer page: 20 px between the blocks, with an optional "Back to …"
/// link on top.
class CustomerPage extends StatelessWidget {
  const CustomerPage({super.key, required this.children, this.backLabel, this.backPath});
  final List<Widget> children;
  final String? backLabel;
  final String? backPath;

  @override
  Widget build(BuildContext context) {
    final hasBack = backLabel != null;
    return PageBody(
      top: hasBack ? 13 : 20, // the link is 44 high, but looks smaller
      children: [
        if (hasBack)
          Align(
            alignment: Alignment.centerLeft,
            child: LinkButton(label: backLabel!, bold: true, onPressed: () => context.go(backPath!)),
          ),
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 20) else if (hasBack) const SizedBox(height: 13),
          children[i],
        ],
      ],
    );
  }
}

/// Page title in the brand font.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.centred = false});
  final String text;
  final bool centred;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text,
            textAlign: centred ? TextAlign.center : null, style: Theme.of(context).textTheme.headlineMedium),
      );
}

/// Underlined text that is easy to tap (44 px high).
class LinkButton extends StatelessWidget {
  const LinkButton({super.key, required this.label, required this.onPressed, this.bold = false, this.semanticsLabel});
  final String label;
  final VoidCallback? onPressed;
  final bool bold;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
          padding: EdgeInsets.symmetric(horizontal: bold ? 0 : 4),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: TextStyle(
            fontFamily: 'Fredoka',
            fontSize: bold ? 16 : 15,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            decoration: TextDecoration.underline,
          ),
        ),
        child: Text(label, semanticsLabel: semanticsLabel),
      );
}

/// White card with an optional heading and 12 px between its rows.
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, this.title, required this.children, this.gap = 12, this.padding = const EdgeInsets.all(16)});
  final String? title;
  final List<Widget> children;
  final double gap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final all = [if (title != null) CardTitle(title!), ...children];
    return Card(
      child: Padding(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < all.length; i++) ...[if (i > 0) SizedBox(height: gap), all[i]],
        ]),
      ),
    );
  }
}

class CardTitle extends StatelessWidget {
  const CardTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(text, style: _strong.copyWith(fontSize: 20, height: 1.3)),
      );
}

/// Items of the same height next to each other.
class EqualGrid extends StatelessWidget {
  const EqualGrid({super.key, required this.children, this.columns = 2, this.gap = 12});
  final List<Widget> children;
  final int columns;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (var row = 0; row < children.length; row += columns) ...[
          if (row > 0) SizedBox(height: gap),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = row; i < row + columns; i++) ...[
                if (i > row) SizedBox(width: gap),
                Expanded(child: i < children.length ? children[i] : const SizedBox()),
              ],
            ]),
          ),
        ],
      ]);
}

/// Name + small text that can be selected (Delivery / Pick up, Cash / DuitNow QR).
class OptionBox extends StatelessWidget {
  const OptionBox({super.key, required this.title, required this.subtitle, required this.selected, required this.onTap});
  final String title;
  final String subtitle;
  final bool selected;

  /// null = cannot be chosen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        enabled: onTap != null,
        label: '$title. $subtitle',
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: selected ? AppColors.sage : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            side: BorderSide(
              color: selected ? AppColors.olive : AppColors.line,
              width: selected ? 2 : AppSpacing.border,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 65),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: _strong.copyWith(height: 1.35, color: onTap == null ? AppColors.muted : null)),
                  Text(subtitle, style: _small.copyWith(height: 1.35)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Delivery / Pick up. Used by the cart and the checkout.
class FulfilmentPicker extends StatelessWidget {
  const FulfilmentPicker({super.key, required this.settings, required this.selected, required this.onChanged});
  final BusinessSettings settings;
  final Fulfilment? selected;

  /// null = locked (while the order is being sent).
  final ValueChanged<Fulfilment>? onChanged;

  @override
  Widget build(BuildContext context) => EqualGrid(gap: 10, children: [
        for (final f in Fulfilment.values)
          OptionBox(
            title: f.label,
            subtitle: !settings.fulfilmentEnabled(f)
                ? 'Not available now'
                : settings.feeFor(f) == 0
                    ? 'Free'
                    : Money.format(settings.feeFor(f)),
            selected: f == selected,
            onTap: settings.fulfilmentEnabled(f) && onChanged != null ? () => onChanged!(f) : null,
          ),
      ]);
}

/// Button for tabs and choices: dark green when selected, dashed border for
/// "+ Write a request", "+ New category" and so on.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, required this.onPressed, this.selected, this.dashed = false});
  final String label;
  final VoidCallback onPressed;

  /// null = not something that can be selected.
  final bool? selected;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    final button = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: on ? AppColors.darkGreen : (dashed ? Colors.transparent : AppColors.card),
        foregroundColor: on ? Colors.white : AppColors.darkGreen,
        side: dashed ? BorderSide.none : null,
      ),
      onPressed: onPressed,
      child: Text(label),
    );
    return Semantics(
      toggled: selected,
      child: dashed ? CustomPaint(foregroundPainter: const _DashedBorder(), child: button) : button,
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.darkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpacing.border;
    final box = RRect.fromRectAndRadius((Offset.zero & size).deflate(0.75), const Radius.circular(AppSpacing.radiusSm));
    for (final m in (Path()..addRRect(box)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}

/// Square − or + button.
class SquareButton extends StatelessWidget {
  const SquareButton({super.key, required this.icon, required this.label, required this.onPressed, this.size = 44, this.plain = false});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;

  /// No border and no background (on the menu cards).
  final bool plain;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: IconButton(
          tooltip: label,
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          style: IconButton.styleFrom(
            minimumSize: Size(size, size),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: plain ? BorderSide.none : BorderSide(color: onPressed == null ? AppColors.line : AppColors.olive, width: AppSpacing.border),
            backgroundColor: plain ? Colors.transparent : AppColors.card,
            foregroundColor: AppColors.darkGreen,
            disabledForegroundColor: AppColors.muted,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
          ),
          icon: Icon(icon, size: 20),
        ),
      );
}

/// Label on the left, value on the right.
class PriceRow extends StatelessWidget {
  const PriceRow(this.label, this.value, {super.key, this.total = false});
  final String label;
  final String value;
  final bool total;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: total ? const TextStyle(fontWeight: FontWeight.w600) : null)),
          const SizedBox(width: 16),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width.clamp(0, 560) * 0.56),
            child: Text(value,
                textAlign: TextAlign.right,
                style: total ? _strong.copyWith(fontSize: 20) : const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      );
}

/// The customer's choices, and the written request in quotation marks.
class NoteText extends StatelessWidget {
  const NoteText(this.note, {super.key, this.boxed = false});
  final LineNote note;

  /// Green box (cart) or small grey text (summaries).
  final bool boxed;

  @override
  Widget build(BuildContext context) {
    final choices = note.choices.join(', ');
    final request = '"${note.request}"';
    final text = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (choices.isNotEmpty)
        Text(choices, style: boxed ? const TextStyle(fontSize: 15, fontWeight: FontWeight.w600) : _small),
      if (note.request.isNotEmpty) Text(request, style: boxed ? const TextStyle(fontSize: 15) : _small),
    ]);
    if (!boxed) return text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(8)),
      child: text,
    );
  }
}

/// "2 × Potato Spring … RM8" with the choice below it.
class ItemRow extends StatelessWidget {
  const ItemRow({super.key, required this.qty, required this.name, required this.totalSen, required this.note});
  final int qty;
  final String name;
  final int totalSen;
  final LineNote note;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PriceRow('$qty × $name', Money.format(totalSen)),
        if (note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: NoteText(note)),
      ]);
}

/// Rows of a saved order: items, delivery and total.
List<Widget> orderRows(Order o) => [
      for (final l in o.lines) ItemRow(qty: l.qty, name: l.name, totalSen: l.lineTotalSen, note: l.lineNote),
      if (o.fulfilment == Fulfilment.delivery)
        PriceRow('Delivery', o.deliveryFeeSen == 0 ? 'Free' : Money.format(o.deliveryFeeSen)),
      const Divider(),
      PriceRow('Total', Money.format(o.totalSen), total: true),
    ];

/// Label above the box, small text below it, and the error next to the field.
class CustomerField extends StatelessWidget {
  const CustomerField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.helper,
    this.tall = false,
    this.maxLength,
    this.validator,
    this.keyboardType,
    this.autofillHints,
    this.onChanged,
    this.enabled = true,
    this.focusNode,
    this.formatters = const [],
    this.obscureText = false,
    this.autofocus = false,
    this.suffix,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final String? helper;
  final bool tall;
  final int? maxLength;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final FocusNode? focusNode;
  final List<TextInputFormatter> formatters;
  final bool obscureText;
  final bool autofocus;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ExcludeSemantics(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            focusNode: focusNode,
            validator: validator,
            maxLines: tall ? 2 : 1,
            inputFormatters: [...formatters, if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
            obscureText: obscureText,
            autofocus: autofocus,
            onFieldSubmitted: onSubmitted,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            onChanged: onChanged,
            enabled: enabled,
            style: enabled ? null : const TextStyle(color: AppColors.muted),
            textInputAction: tall ? null : (onSubmitted == null ? TextInputAction.next : TextInputAction.done),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: InputDecoration(
              hintText: hint,
              hintMaxLines: 2,
              errorMaxLines: 3,
              suffixIcon: suffix,
              contentPadding: tall ? const EdgeInsets.fromLTRB(14, 12, 14, 27) : const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
          ),
        ),
        if (helper != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(helper!, style: _small)),
      ]);
}

/// Status as a coloured label with words.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.text, this.tone, {super.key});
  StatusLabel.order(OrderStatus s, {super.key})
      : text = s.label,
        tone = OrderStatusBadge.toneOf(s);
  final String text;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppBadge.colours(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

/// White label with a red border: Sold out, Cancelled, Rejected (admin site).
class RedLabel extends StatelessWidget {
  const RedLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.red, width: AppSpacing.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.red)),
      );
}

/// Green circle with a tick.
class TickCircle extends StatelessWidget {
  const TickCircle({super.key, this.size = 26});
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _TickPainter());
}

class _TickPainter extends CustomPainter {
  const _TickPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 26);
    canvas.drawCircle(const Offset(13, 13), 13, Paint()..color = AppColors.olive);
    canvas.drawPath(
      Path()
        ..moveTo(7.5, 13.5)
        ..lineTo(11.2, 17.2)
        ..lineTo(18.5, 9.2),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) => false;
}

/// Label and text for the estimated time of an order.
(String, String) orderTime(Order o) {
  final delivery = o.fulfilment == Fulfilment.delivery;
  if (o.status == OrderStatus.submitted) return ('Time', 'Waiting for Santai Bites');
  if (o.status == OrderStatus.readyForPickup) return ('Time', 'Ready now');
  return (delivery ? 'Should arrive' : 'Should be ready', o.estimate.isEmpty ? 'Waiting for Santai Bites' : o.estimate);
}

/// The steps of an order with their times.
class OrderSteps extends StatelessWidget {
  const OrderSteps({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final track = OrderStatus.track(o.fulfilment);
    final ended = o.status.isEndedEarly;
    final reached = ended
        ? track.lastIndexWhere((s) => o.statusTimes.containsKey(s.id)).clamp(0, track.length - 1)
        : track.indexOf(o.status);
    // A rejected or cancelled order stops after its last step.
    final steps = ended ? [...track.take(reached + 1), o.status] : track;
    String time(OrderStatus s) => o.statusTimes[s.id] == null ? '' : MyTime.time(o.statusTimes[s.id]!);

    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        _StepRow(
          status: steps[i],
          state: ended && i > reached
              ? _StepState.stopped
              : i < reached || (i == reached && (ended || o.status.isCompleted))
                  ? _StepState.done
                  : i == reached
                      ? _StepState.now
                      : _StepState.later,
          time: i == reached && !o.status.isFinal ? 'Now' : time(steps[i]),
          isLast: i == steps.length - 1,
        ),
    ]);
  }
}

enum _StepState { done, now, later, stopped }

class _StepRow extends StatelessWidget {
  const _StepRow({required this.status, required this.state, required this.time, required this.isLast});
  final OrderStatus status;
  final _StepState state;
  final String time;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final later = state == _StepState.later;
    Widget ring(double width, Color colour) => Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle, color: AppColors.card, border: Border.all(color: colour, width: width)),
        );
    final marker = switch (state) {
      _StepState.done => const TickCircle(),
      _StepState.now => ring(8, AppColors.olive),
      _StepState.later => ring(2, AppColors.muted),
      _StepState.stopped => const Icon(Icons.cancel, size: 26, color: AppColors.red),
    };
    return MergeSemantics(
      child: Semantics(
        label: switch (state) { _StepState.done => 'Done', _StepState.later => 'Not yet', _ => null },
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              marker,
              if (!isLast)
                Expanded(child: Container(width: 3, color: state == _StepState.done ? AppColors.olive : AppColors.line)),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 4 : (later ? 20 : 14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Text(status.label,
                          style: later
                              ? const TextStyle(color: AppColors.muted)
                              : _strong.copyWith(
                                  fontSize: state == _StepState.now ? 18 : 16,
                                  color: state == _StepState.stopped ? AppColors.red : null)),
                    ),
                    const SizedBox(width: 8),
                    Text(time, style: _small),
                  ]),
                  if (!later) Text(status.customerDescription, style: _small),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Red border, used for "Sold out".
class SoldOutBox extends StatelessWidget {
  const SoldOutBox({super.key});

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.red, width: AppSpacing.border),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: const Text('Sold out', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.red)),
      );
}

/// "our stall in Ghedup" -> "Our stall in Ghedup".
String capitalised(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
