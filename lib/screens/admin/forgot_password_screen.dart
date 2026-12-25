import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/operator_session.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/validators.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/layout.dart';

/// Reset the password with Firebase's email.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<OperatorSession>().sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      // Do not reveal whether an account exists: show the same answer, unless
      // the email itself is written wrongly.
      final msg = friendlyError(e);
      if (mounted) setState(() => msg.contains('valid email') ? _error = msg : _sent = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      SignInColumn(formKey: _formKey, title: 'Reset password', subtitle: 'We will send a reset link to your email.', children: [
        CustomerField(
          label: 'Email',
          controller: _email,
          hint: 'admin@santaibites.demo',
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          validator: Validators.email,
          onSubmitted: (_) => _send(),
        ),
        if (_sent)
          const NoticeBox(
            tone: NoticeTone.success,
            message: 'If this email has an account, the link is on its way. Please also check your spam folder.',
          ),
        if (_error != null) NoticeBox(tone: NoticeTone.danger, message: _error!),
        FilledButton(onPressed: _busy ? null : _send, child: Text(_sent ? 'Send again' : 'Send reset link')),
        Center(child: LinkButton(label: 'Back to sign in', bold: true, onPressed: () => context.go('/admin/login'))),
      ]);
}
