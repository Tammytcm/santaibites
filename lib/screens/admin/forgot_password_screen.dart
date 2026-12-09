import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../state/operator_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/validators.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';

/// Password recovery (Figure 18) using Firebase's reset email.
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
      // Firebase may not reveal whether an email exists (privacy). We show
      // the same success message unless the email format itself is wrong.
      final msg = friendlyError(e);
      if (mounted) {
        setState(() {
          if (msg.contains('valid email')) {
            _error = msg;
          } else {
            _sent = true;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(maxWidth: 480, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => context.go('/admin/login'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Back to sign in'),
        ),
      ),
      const PageHeader(
        eyebrow: 'Account recovery',
        title: 'Reset admin password',
        subtitle: 'Enter the email linked to the admin account. We will send a secure recovery link.',
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LabeledField(
                label: 'Admin email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                onSubmitted: (_) => _send(),
              ),
              if (_sent) ...[
                const NoticeBox(
                  tone: NoticeTone.success,
                  message: 'If this email belongs to an operator account, a recovery link has been sent. '
                      'Check your inbox (and spam folder).',
                ),
                gap12,
              ],
              if (_error != null) ...[
                NoticeBox(tone: NoticeTone.danger, message: _error!),
                gap12,
              ],
              FilledButton(
                onPressed: _busy ? null : _send,
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(_sent ? 'Send again' : 'Send recovery link'),
              ),
            ]),
          ),
        ),
      ),
      if (AppConfig.useEmulator) ...[
        gap12,
        const Text('Demo mode: no real email is sent. The link appears in the Emulator UI (http://localhost:4000/auth).',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
      ],
    ]);
  }
}
