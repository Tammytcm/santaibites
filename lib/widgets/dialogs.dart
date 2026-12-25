import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'customer_ui.dart';

/// Outlined red button (reject, cancel, delete).
final dangerButton = OutlinedButton.styleFrom(
  foregroundColor: AppColors.red,
  side: const BorderSide(color: AppColors.red, width: 1.5),
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 17, fontWeight: FontWeight.w600),
);

/// Outlined button with the larger text of the final design.
final bigOutlined = OutlinedButton.styleFrom(
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 17, fontWeight: FontWeight.w600),
);

/// Pop-up of the final design: 480 wide, near the top, on a dark green shade.
Future<T?> showPopup<T>(BuildContext context, WidgetBuilder builder) => showDialog<T>(
      context: context,
      barrierColor: AppColors.darkGreen.withValues(alpha: 0.6),
      builder: builder,
    );

class Popup extends StatelessWidget {
  const Popup({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final roomy = screen.width >= 600 && screen.height >= 700;
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.fromLTRB(16, roomy ? 110 : 24, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.darkGreen, width: 2),
      ),
      child: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(roomy ? 24 : 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Semantics(
              header: true,
              namesRoute: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            for (final c in children) ...[const SizedBox(height: 14), c],
          ]),
        ),
      ),
    );
  }
}

/// Asks before something that cannot be undone. The safe answer is the green button.
Future<bool> confirmDanger(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  required String no,
}) async =>
    await showPopup<bool>(
      context,
      (ctx) => Popup(title: title, children: [
        Text(message),
        OutlinedButton(style: dangerButton, onPressed: () => Navigator.pop(ctx, true), child: Text(yes)),
        FilledButton(onPressed: () => Navigator.pop(ctx, false), child: Text(no)),
      ]),
    ) ??
    false;

/// One text field in a pop-up. Returns null when it is closed.
/// [check] returns the error for a text, or null when it is fine.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String hint,
  required String helper,
  required String confirm,
  required String? Function(String) check,
}) =>
    showPopup<String>(
      context,
      (_) => _TextPopup(
        title: title,
        label: label,
        hint: hint,
        helper: helper,
        check: check,
        buttons: (submit, close) => [
          FilledButton(onPressed: submit, child: Text(confirm)),
          OutlinedButton(style: bigOutlined, onPressed: close, child: const Text('Cancel')),
        ],
      ),
    );

/// Asks for the reason to reject or cancel an order. The customer sees it.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  required List<String> suggestions,
}) =>
    showPopup<String>(
      context,
      (_) => _TextPopup(
        title: title,
        message: message,
        suggestions: suggestions,
        label: 'Reason (the customer sees this)',
        hint: 'Choose one above or write it here',
        maxLength: 200,
        check: (t) => t.length < 3 ? 'Please give a short reason.' : null,
        buttons: (submit, close) => [
          OutlinedButton(style: dangerButton, onPressed: submit, child: Text(yes)),
          FilledButton(onPressed: close, child: const Text('Keep order')),
        ],
      ),
    );

class _TextPopup extends StatefulWidget {
  const _TextPopup({
    required this.title,
    required this.label,
    required this.hint,
    required this.check,
    required this.buttons,
    this.message,
    this.helper,
    this.suggestions = const [],
    this.maxLength,
  });

  final String title;
  final String? message;
  final String label;
  final String hint;
  final String? helper;
  final List<String> suggestions;
  final int? maxLength;
  final String? Function(String) check;
  final List<Widget> Function(VoidCallback submit, VoidCallback close) buttons;

  @override
  State<_TextPopup> createState() => _TextPopupState();
}

class _TextPopupState extends State<_TextPopup> {
  final _form = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _text.text.trim());
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Popup(title: widget.title, children: [
          if (widget.message != null) Text(widget.message!),
          if (widget.suggestions.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in widget.suggestions)
                PillButton(
                  label: s,
                  selected: _text.text == s,
                  onPressed: () => setState(() => _text.text = s),
                ),
            ]),
          CustomerField(
            label: widget.label,
            controller: _text,
            hint: widget.hint,
            autofocus: widget.suggestions.isEmpty,
            formatters: [LengthLimitingTextInputFormatter(widget.maxLength)],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            validator: (v) => widget.check((v ?? '').trim()),
          ),
          if (widget.helper != null) Text(widget.helper!, style: Theme.of(context).textTheme.bodySmall),
          ...widget.buttons(_submit, () => Navigator.pop(context)),
        ]),
      );
}
