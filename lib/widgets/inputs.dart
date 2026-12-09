import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Text field with the label shown ABOVE the box (as in the storyboard),
/// a required marker, hint and validation message.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.required = false,
    this.validator,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.obscureText = false,
    this.suffix,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.textInputAction,
    this.enabled = true,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final bool required;
  final String? Function(String?)? validator;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text('$label${required ? ' *' : ''}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          ),
          const SizedBox(height: 6),
          Semantics(
            // Screen readers announce the label drawn above the box.
            label: '$label${required ? ', required' : ''}',
            child: TextFormField(
              controller: controller,
              validator: validator,
              maxLines: maxLines,
              maxLength: maxLength,
              keyboardType: keyboardType,
              obscureText: obscureText,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
              onChanged: onChanged,
              enabled: enabled,
              textInputAction: textInputAction,
              onFieldSubmitted: onSubmitted,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                hintText: hint,
                helperText: helper,
                helperMaxLines: 3,
                suffixIcon: suffix,
                counterText: maxLength != null && maxLines > 1 ? null : '',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Large selectable card with a radio-style marker (fulfilment, payment,
/// business status). Whole card is tappable and keyboard-focusable.
class ChoiceCard<T> extends StatelessWidget {
  const ChoiceCard({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.icon,
    this.enabled = true,
  });

  final T value;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      enabled: enabled,
      label: '$title${subtitle != null ? '. $subtitle' : ''}',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.cream : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: enabled && onChanged != null ? () => onChanged!(value) : null,
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: selected ? AppColors.primary : AppColors.textMuted, size: 22),
                  const SizedBox(width: 10),
                  if (icon != null) ...[Icon(icon, size: 20, color: AppColors.textDark), const SizedBox(width: 8)],
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textDark)),
                      if (subtitle != null)
                        Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal list of filter "pills" (All / Lokching / Potato / Drinks).
class FilterPills<T> extends StatelessWidget {
  const FilterPills({super.key, required this.options, required this.selected, required this.onSelected, required this.labelOf});

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final o in options)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              selected: o == selected,
              button: true,
              child: o == selected
                  ? FilledButton(onPressed: () => onSelected(o), child: Text(labelOf(o)))
                  : OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.border),
                        foregroundColor: AppColors.textDark,
                      ),
                      onPressed: () => onSelected(o),
                      child: Text(labelOf(o)),
                    ),
            ),
          ),
      ]),
    );
  }
}

/// − qty + control with large touch targets and limits.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({super.key, required this.value, required this.onChanged, this.min = 1, this.max = 20, this.itemName = ''});

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String itemName;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback? onTap) => SizedBox(
          width: 40,
          height: 40,
          child: IconButton.outlined(
            tooltip: tip,
            onPressed: onTap,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              side: BorderSide(color: onTap == null ? AppColors.border : AppColors.borderWarm),
              backgroundColor: AppColors.cream,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            icon: Icon(icon, size: 18),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.remove, 'Decrease quantity${itemName.isEmpty ? '' : ' of $itemName'}', value > min ? () => onChanged(value - 1) : null),
      Semantics(
        liveRegion: true,
        label: 'Quantity $value',
        child: SizedBox(
          width: 40,
          child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      ),
      btn(Icons.add, 'Increase quantity${itemName.isEmpty ? '' : ' of $itemName'}', value < max ? () => onChanged(value + 1) : null),
    ]);
  }
}
