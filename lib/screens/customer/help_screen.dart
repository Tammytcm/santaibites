import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/customer_ui.dart';
import 'order_tracking_screen.dart';

/// Help – FR-04.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _questions = [
    ('How can I pay?', 'Cash or DuitNow QR. We send the QR on WhatsApp after we accept your order.'),
    ('Can I change my order?', 'Message us on WhatsApp before we start preparing it.'),
    ('Where is my order number?', 'Open My order. The number starts with SB.'),
    ('What if my order is late?', 'Check the new time in My order, or message us.'),
  ];

  @override
  Widget build(BuildContext context) => CustomerPage(children: [
        const PageTitle('Help'),
        const CustomerCard(title: 'Something wrong?', children: [
          Text('Tell us privately on WhatsApp. Only the Santai Bites team will see it.'),
          WhatsAppButton(main: true, message: 'Hi Santai Bites, I need help.'),
        ]),
        CustomerCard(title: 'Common questions', gap: 0, children: [
          const SizedBox(height: 4),
          for (var i = 0; i < _questions.length; i++) ...[
            if (i > 0) const Divider(),
            _Question(question: _questions[i].$1, answer: _questions[i].$2),
          ],
        ]),
      ]);
}

/// A question that opens and closes.
class _Question extends StatefulWidget {
  const _Question({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.centerLeft,
              child: Row(children: [
                // The icon has empty space on its left side.
                Transform.translate(
                  offset: const Offset(-7, 0),
                  child: Icon(_open ? Icons.arrow_drop_down : Icons.arrow_right, size: 26, color: AppColors.darkGreen),
                ),
                Expanded(
                  child: Transform.translate(
                    offset: const Offset(-8, 0),
                    child: Text(widget.question,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.darkGreen)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (_open) Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(widget.answer)),
      ]);
}
