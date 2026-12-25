import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/operator_session.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/validators.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/layout.dart';

/// Admin sign in – NF-01, NF-04, NF-07. Uses Firebase Authentication.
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
    return SignInColumn(formKey: _formKey, title: 'Admin sign in', subtitle: 'For the Santai Bites team only.', children: [
      if (session.state == OperatorState.notAuthorised)
        const NoticeBox(
          tone: NoticeTone.danger,
          message: 'This account cannot open the admin site. Please ask the owner to add it.',
        ),
      CustomerField(
        label: 'Email',
        controller: _email,
        hint: 'admin@santaibites.demo',
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.username, AutofillHints.email],
        validator: Validators.email,
      ),
      CustomerField(
        label: 'Password',
        controller: _password,
        hint: 'Your password',
        obscureText: _hide,
        autofillHints: const [AutofillHints.password],
        validator: (v) => (v ?? '').isEmpty ? 'Please enter your password.' : null,
        onSubmitted: (_) => _signIn(),
        suffix: IconButton(
          tooltip: _hide ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _hide = !_hide),
          icon: Icon(_hide ? Icons.visibility : Icons.visibility_off, size: 20),
        ),
      ),
      if (_error != null) NoticeBox(tone: NoticeTone.danger, message: _error!),
      FilledButton(onPressed: _busy ? null : _signIn, child: Text(_busy ? 'Signing in…' : 'Sign in')),
      Center(
        child: LinkButton(label: 'Forgot password?', bold: true, onPressed: () => context.go('/admin/forgot-password')),
      ),
    ]);
  }
}
