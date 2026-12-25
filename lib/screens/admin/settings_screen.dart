import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_settings.dart';
import '../../services/demo_data_service.dart';
import '../../state/admin_data.dart';
import '../../state/operator_session.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/validators.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Business details, payment, account and the sample data – FR-03, FR-04, FR-10; NF-07.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  final _pickup = TextEditingController();
  final _duitnow = TextEditingController();
  final _account = TextEditingController();
  bool _cod = true, _cop = true, _duit = false;
  bool _more = false;
  bool _filled = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _location, _phone, _email, _whatsapp, _pickup, _duitnow, _account]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(BusinessSettings s) {
    // First run: start with the sample texts, but without contact details.
    final src = s.exists ? s : DemoDataService.settings.copyWith(contactNumber: '', whatsappNumber: '', email: '');
    _name.text = src.businessName;
    _location.text = src.location;
    _phone.text = src.contactNumber;
    _email.text = src.email;
    _whatsapp.text = src.whatsappNumber.isEmpty ? '' : Validators.displayPhone(src.whatsappNumber);
    _pickup.text = src.pickupLocation;
    _duitnow.text = src.duitNowDetails;
    _cod = src.acceptCashOnDelivery;
    _cop = src.acceptCashOnPickup;
    _duit = src.acceptDuitNow;
    _filled = true;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _more = true); // a field with a problem can be in there
      showMessage(context, 'Please check the red text.', error: true);
      return;
    }
    if (!_cod && !_cop && !_duit) {
      showMessage(context, 'Choose at least one way to pay.', error: true);
      return;
    }
    final data = context.read<AdminData>();
    final current = data.settings;
    // Fields that are not on this page (also isDemo) stay as they are.
    final base = current.exists ? current : DemoDataService.settings.copyWith(status: current.status, isDemo: false);
    final updated = base.copyWith(
      businessName: _name.text.trim(),
      location: _location.text.trim(),
      contactNumber: _phone.text.trim(),
      email: _email.text.trim(),
      whatsappNumber: _whatsapp.text.trim().isEmpty ? '' : Validators.toWhatsApp(_whatsapp.text),
      pickupLocation: _pickup.text.trim(),
      acceptCashOnDelivery: _cod,
      acceptCashOnPickup: _cop,
      acceptDuitNow: _duit,
      duitNowDetails: _duitnow.text.trim(),
    );
    await _guard(() async {
      await data.repo.saveSettings(updated);
      return 'Saved. Customers see it now.';
    });
  }

  /// Runs [action] and shows the text it returns.
  Future<void> _guard(Future<String> Function() action) async {
    setState(() => _busy = true);
    try {
      final done = await action();
      if (mounted) showMessage(context, done);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadDemo() async {
    final demo = context.read<DemoDataService>();
    final yes = await confirmDanger(
      context,
      title: 'Load the demo data again?',
      message: 'The sample menu and the sample orders go back to the start. Your own items and real orders stay.',
      yes: 'Yes, load demo data',
      no: 'No, go back',
    );
    if (!yes || !mounted) return;
    await _guard(demo.loadDemoData);
    if (mounted) setState(() => _filled = false);
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    final session = context.watch<OperatorSession>();
    if (data.loading) return const LoadingView();
    if (data.error != null) return ErrorView(message: data.error!);
    final s = data.settings;
    if (!_filled) _fill(s);
    if (_account.text != session.email) _account.text = session.email;

    return Form(
      key: _formKey,
      child: AdminPage(children: [
        AdminTitle('Settings',
            trailing: FilledButton(onPressed: _busy ? null : _save, child: const Text('Save changes'))),
        if (!s.exists)
          const NoticeBox(
            tone: NoticeTone.warning,
            title: 'The shop is not set up yet',
            message: 'Customers cannot order. Fill in this page and save it, or load the demo data below.',
          ),
        CustomerCard(title: 'Your business', children: [
          CustomerField(label: 'Name', controller: _name, hint: 'Santai Bites', maxLength: 80,
              validator: (v) => Validators.required(v, 'Name', max: 80)),
          CustomerField(label: 'Location', controller: _location, hint: 'Example: Ghedup, near UUM', maxLength: 120),
          AdminColumns(left: [
            CustomerField(label: 'Phone', controller: _phone, hint: '012 345 6789',
                keyboardType: TextInputType.phone, maxLength: 20),
          ], right: [
            CustomerField(label: 'Email', controller: _email, hint: 'hello@santaibites.demo',
                keyboardType: TextInputType.emailAddress, maxLength: 80,
                validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v)),
          ]),
        ]),
        AdminColumns(left: [
          CustomerCard(title: 'How customers can pay', children: [
            SwitchBox(checkbox: true, title: 'Cash on delivery', value: _cod, onChanged: (v) => setState(() => _cod = v)),
            SwitchBox(checkbox: true, title: 'Cash at pick up', value: _cop, onChanged: (v) => setState(() => _cop = v)),
            SwitchBox(checkbox: true, title: 'DuitNow QR', value: _duit, onChanged: (v) => setState(() => _duit = v)),
          ]),
        ], right: [
          CustomerCard(title: 'Your account', children: [
            CustomerField(label: 'Sign in email', controller: _account, hint: '', enabled: false),
            OutlinedButton(
              style: bigOutlined,
              onPressed: _busy
                  ? null
                  : () => _guard(() async {
                        await session.sendPasswordReset(session.email);
                        return 'We sent a link to ${session.email}.';
                      }),
              child: const Text('Change password'),
            ),
            OutlinedButton(
              style: bigOutlined,
              onPressed: () async {
                await session.signOut();
                if (context.mounted) context.go('/admin/login');
              },
              child: const Text('Log out'),
            ),
          ]),
        ]),
        CustomerCard(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), children: [
          MoreSection(title: 'More details', open: _more, onToggle: () => setState(() => _more = !_more), children: [
            CustomerField(
              label: 'WhatsApp number',
              controller: _whatsapp,
              hint: '012 345 6789',
              helper: 'For the WhatsApp buttons on the customer site.',
              keyboardType: TextInputType.phone,
              maxLength: 20,
              validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.phone(v),
            ),
            CustomerField(
              label: 'Pick up place',
              controller: _pickup,
              hint: 'Example: our stall in Ghedup',
              maxLength: 200,
              validator: (v) => s.pickupEnabled && (v ?? '').trim().isEmpty ? 'Please enter the pick up place.' : null,
            ),
            CustomerField(
              label: 'DuitNow text',
              controller: _duitnow,
              hint: 'Example: we send the QR on WhatsApp',
              helper: 'Everyone can read this. Do not write bank login details.',
              tall: true,
              maxLength: 200,
            ),
            const SizedBox(height: 4),
          ]),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('For testing', style: adminStrong),
          const SizedBox(height: 2),
          const Text('Puts the sample menu and the sample orders back to the start. Real orders stay.', style: adminSmall),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _busy ? null : _loadDemo, child: const Text('Load / reset demo data')),
        ]),
      ]),
    );
  }
}
