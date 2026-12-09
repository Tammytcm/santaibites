import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../models/business_settings.dart';
import '../../services/demo_data_service.dart';
import '../../state/admin_data.dart';
import '../../state/operator_session.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';

/// Settings (Figure 17) – FR-03, FR-04, FR-10; NF-07.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _tagline = TextEditingController();
  final _location = TextEditingController();
  final _contact = TextEditingController();
  final _email = TextEditingController();
  final _whatsapp = TextEditingController();
  final _duitnow = TextEditingController();
  final _about = TextEditingController();
  bool _cod = true, _cop = true, _duit = false, _isDemo = false;
  bool _filled = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _tagline, _location, _contact, _email, _whatsapp, _duitnow, _about]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(BusinessSettings s) {
    final src = s.exists ? s : DemoDataService.settings.copyWith(
        businessName: 'Santai Bites', contactNumber: '', whatsappNumber: '', email: '');
    _name.text = src.businessName;
    _tagline.text = src.tagline;
    _location.text = src.location;
    _contact.text = src.contactNumber;
    _email.text = src.email;
    _whatsapp.text = src.whatsappNumber;
    _duitnow.text = src.duitNowDetails;
    _about.text = src.aboutText;
    _cod = src.acceptCashOnDelivery;
    _cop = src.acceptCashOnPickup;
    _duit = src.acceptDuitNow;
    _isDemo = s.exists ? s.isDemo : false;
    _filled = true;
  }

  Future<void> _save(BusinessSettings current) async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Please fix the highlighted fields.', error: true);
      return;
    }
    if (!_cod && !_cop && !_duit) {
      showMessage(context, 'Choose at least one payment method.', error: true);
      return;
    }
    final base = current.exists
        ? current
        : DemoDataService.settings.copyWith(status: current.status);
    final updated = base.copyWith(
      businessName: _name.text.trim(),
      tagline: _tagline.text.trim(),
      location: _location.text.trim(),
      contactNumber: _contact.text.trim(),
      email: _email.text.trim(),
      whatsappNumber: _whatsapp.text.trim().isEmpty ? '' : Validators.toWhatsApp(_whatsapp.text),
      acceptCashOnDelivery: _cod,
      acceptCashOnPickup: _cop,
      acceptDuitNow: _duit,
      duitNowDetails: _duitnow.text.trim(),
      aboutText: _about.text.trim(),
      isDemo: _isDemo,
    );
    await _guard(() => context.read<AdminData>().repo.saveSettings(updated), 'Settings saved. The whole site uses them now.');
  }

  Future<void> _guard(Future<void> Function() f, String ok) async {
    setState(() => _busy = true);
    try {
      await f();
      if (mounted) showMessage(context, ok);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    final session = context.watch<OperatorSession>();
    if (data.loading) return const LoadingView();
    final s = data.settings;
    if (!_filled) _fill(s);
    final demo = context.read<DemoDataService>();

    return PageBody(maxWidth: 760, children: [
      const PageHeader(eyebrow: 'Admin portal', title: 'Settings', subtitle: 'Business details, payment methods, account access and demo data.'),
      if (!s.exists) ...[
        const NoticeBox(
          tone: NoticeTone.warning,
          title: 'No business settings yet',
          message: 'Customers cannot order until settings exist. Load the demo data below, or fill in this form and save.',
        ),
        gap12,
      ],
      Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionCard(
            title: 'Business information',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LabeledField(label: 'Business name', required: true, controller: _name, maxLength: 80,
                  validator: (v) => Validators.required(v, 'Business name', max: 80)),
              LabeledField(label: 'Tagline', controller: _tagline, maxLength: 60),
              LabeledField(label: 'Business location', controller: _location, maxLength: 120),
              ResponsiveGrid(minItemWidth: 220, children: [
                LabeledField(label: 'Contact number', controller: _contact, keyboardType: TextInputType.phone, maxLength: 20),
                LabeledField(label: 'Contact email', controller: _email, keyboardType: TextInputType.emailAddress, maxLength: 80,
                    validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v)),
              ]),
              LabeledField(
                label: 'WhatsApp number for customers',
                controller: _whatsapp,
                hint: 'e.g. 012 345 6789',
                helper: 'Used by the "Contact Santai Bites on WhatsApp" buttons.',
                keyboardType: TextInputType.phone,
                maxLength: 20,
                validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.phone(v),
              ),
              LabeledField(label: 'About text (home page)', controller: _about, maxLines: 2, maxLength: 200),
            ]),
          ),
          gap12,
          SectionCard(
            title: 'Accepted payment methods',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Cash on delivery'), value: _cod, onChanged: (v) => setState(() => _cod = v ?? false)),
              CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('DuitNow QR / bank transfer'), value: _duit, onChanged: (v) => setState(() => _duit = v ?? false)),
              CheckboxListTile(contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Cash on pickup'), value: _cop, onChanged: (v) => setState(() => _cop = v ?? false)),
              if (_duit)
                LabeledField(
                  label: 'DuitNow / transfer instructions shown to customers',
                  controller: _duitnow,
                  helper: 'Do not put private bank login details here. This text is public.',
                  maxLines: 2,
                  maxLength: 200,
                ),
              const Text('These options are shown on the customer checkout page.', style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
            ]),
          ),
          gap12,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('These are demo settings', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('When on, "Load / reset demo data" may overwrite them. Turn off once you enter real details.'),
            value: _isDemo,
            onChanged: (v) => setState(() => _isDemo = v),
          ),
          gap8,
          FilledButton(onPressed: _busy ? null : () => _save(s), child: const Text('Save settings')),
        ]),
      ),
      gap16,
      SectionCard(
        title: 'Admin account',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InfoRow(label: 'Login email', value: session.email),
          if (session.displayName.isNotEmpty) InfoRow(label: 'Name', value: session.displayName),
          gap8,
          const Text('Operators are added by the owner in the Firebase Console (Authentication + operators collection). '
              'See docs/FIREBASE_SETUP.md.', style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
          gap8,
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () => _guard(() => session.sendPasswordReset(session.email), 'Password reset email sent to ${session.email}.'),
              icon: const Icon(Icons.lock_reset, size: 18),
              label: const Text('Change password (email link)'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await session.signOut();
                if (context.mounted) context.go('/admin/login');
              },
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign out'),
            ),
          ]),
        ]),
      ),
      gap16,
      SectionCard(
        title: 'Demonstration data',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            AppConfig.useEmulator
                ? 'You are in DEMO MODE (local emulator). Nothing here touches a real database.'
                : 'You are connected to the real Firebase project.',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          gap4,
          const Text('Loads a fictional menu, business settings and 4 sample orders, all marked as demo data. '
              'Removing demo data deletes ONLY items marked as demo – real menu items and real customer orders are never deleted.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          gap12,
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      final ok = await confirmAction(context,
                          title: 'Load / reset demo data?',
                          message: 'Demo menu items and demo orders will be (re)created. Real data is kept.',
                          confirmLabel: 'Load demo data');
                      if (!ok) return;
                      String msg = '';
                      await _guard(() async => msg = await demo.loadDemoData(), 'Demo data loaded.');
                      if (msg.isNotEmpty && context.mounted) {
                        setState(() => _filled = false);
                        showMessage(context, msg);
                      }
                    },
              icon: const Icon(Icons.auto_awesome, size: 18),
              label: const Text('Load / reset demo data'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.dangerBorder)),
              onPressed: _busy
                  ? null
                  : () async {
                      final ok = await confirmAction(context,
                          title: 'Remove demo data?',
                          message: 'Deletes demo menu items and demo orders only. Business settings stay as they are.',
                          confirmLabel: 'Remove demo data',
                          danger: true);
                      if (!ok) return;
                      await _guard(() => demo.deleteDemoData(), 'Demo items and orders removed.');
                    },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Remove demo data'),
            ),
          ]),
        ]),
      ),
    ]);
  }
}
