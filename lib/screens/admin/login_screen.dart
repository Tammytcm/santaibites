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

/// Admin login (Figure 8) – NF-01, NF-04, NF-07. Uses Firebase Authentication.
/// No credentials are stored in the source code.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key, this.redirectTo});
  final String? redirectTo;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<OperatorSession>().signIn(_email.text, _password.text);
      if (mounted) context.go(widget.redirectTo ?? '/admin');
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<OperatorSession>();
    return PageBody(maxWidth: 480, children: [
      gap16,
      const Icon(Icons.kebab_dining, size: 44, color: AppColors.primary),
      gap8,
      Text('ADMIN PORTAL', textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
      gap4,
      Semantics(
        header: true,
        child: Text('Sign in to manage orders', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
      ),
      gap4,
      const Text('Authorised Santai Bites operators only.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
      gap16,
      if (session.state == OperatorState.notAuthorised) ...[
        const NoticeBox(
          tone: NoticeTone.danger,
          message: 'This account is signed in but is not an authorised operator. Ask the owner to add it in the Firebase Console.',
        ),
        gap12,
      ],
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                LabeledField(
                  label: 'Admin email',
                  controller: _email,
                  hint: 'name@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  validator: Validators.email,
                  textInputAction: TextInputAction.next,
                ),
                LabeledField(
                  label: 'Password',
                  controller: _password,
                  obscureText: _hide,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) => (v ?? '').isEmpty ? 'Please enter your password.' : null,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _signIn(),
                  suffix: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                  ),
                ),
                if (_error != null) ...[
                  NoticeBox(tone: NoticeTone.danger, message: _error!),
                  gap12,
                ],
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  child: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Sign in  →'),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.go('/admin/forgot-password'),
                    child: const Text('Forgot password?'),
                  ),
                ),
                if (AppConfig.useEmulator)
                  const Text('Demo mode: use the operator account created by tools/create_demo_operator.mjs.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
          ),
        ),
      ),
      gap12,
      OutlinedButton(onPressed: () => context.go('/'), child: const Text('Return to customer site')),
    ]);
  }
}
