import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_settings.dart';
import '../../models/business_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/states.dart';
import 'admin_common.dart';

const prepTimeOptions = ['10–15 minutes', '15–25 minutes', '20–30 minutes', '30–45 minutes', '45–60 minutes'];

/// Business availability (Figure 14) – FR-03, FR-04, FR-08, FR-10.
class BusinessScreen extends StatefulWidget {
  const BusinessScreen({super.key});

  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hours = TextEditingController();
  final _fee = TextEditingController();
  final _areas = TextEditingController();
  final _pickup = TextEditingController();
  final _announcement = TextEditingController();
  String _prep = prepTimeOptions[1];
  bool _delivery = true;
  bool _pickupOn = true;
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_hours, _fee, _areas, _pickup, _announcement]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(BusinessSettings s) {
    _hours.text = s.operatingHours;
    _fee.text = Money.plain(s.deliveryFeeSen);
    _areas.text = s.serviceAreas;
    _pickup.text = s.pickupLocation;
    _announcement.text = s.announcement;
    _prep = s.prepTime.isEmpty ? prepTimeOptions[1] : s.prepTime;
    _delivery = s.deliveryEnabled;
    _pickupOn = s.pickupEnabled;
    _filled = true;
  }

  Future<void> _save(BusinessSettings current, {BusinessStatus? status, String? done}) async {
    if (status == null && !_formKey.currentState!.validate()) {
      showMessage(context, 'Please fix the highlighted fields.', error: true);
      return;
    }
    if (status == null && !_delivery && !_pickupOn) {
      showMessage(context, 'Turn on delivery or pickup (or set the status to Closed).', error: true);
      return;
    }
    final updated = status != null
        ? current.copyWith(status: status)
        : current.copyWith(
            operatingHours: _hours.text.trim(),
            prepTime: _prep,
            deliveryEnabled: _delivery,
            pickupEnabled: _pickupOn,
            deliveryFeeSen: Money.parseToSen(_fee.text) ?? 0,
            serviceAreas: _areas.text.trim(),
            pickupLocation: _pickup.text.trim(),
            announcement: _announcement.text.trim(),
          );
    setState(() => _saving = true);
    try {
      await context.read<AdminData>().repo.saveSettings(updated);
      if (mounted) showMessage(context, done ?? 'Saved. The customer site is updated.');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView();
    final s = data.settings;
    if (!s.exists) return const PageBody(children: [SetupNotice()]);
    if (!_filled) _fill(s);
    final prepOptions = {...prepTimeOptions, _prep}.toList();

    return PageBody(maxWidth: 760, children: [
      const PageHeader(eyebrow: 'Business settings', title: 'Business availability', subtitle: 'Manage the details customers see before they place an order.'),
      SectionCard(
        title: 'Operating status',
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Changing this status updates the customer home page immediately.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          gap8,
          ResponsiveGrid(minItemWidth: 150, spacing: 8, children: [
            for (final st in BusinessStatus.values)
              ChoiceCard<BusinessStatus>(
                value: st,
                groupValue: s.status,
                title: st.label,
                subtitle: switch (st) {
                  BusinessStatus.open => 'Taking orders',
                  BusinessStatus.paused => 'Browse only, short break',
                  BusinessStatus.closed => 'Browse only',
                },
                enabled: !_saving,
                onChanged: (v) => _save(s, status: v, done: 'Status set to ${v.label}. Customers see it now.'),
              ),
          ]),
        ]),
      ),
      gap12,
      Form(
        key: _formKey,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionCard(
            title: 'Operating and preparation times',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LabeledField(label: 'Operating hours', controller: _hours, hint: 'e.g. 4:00 PM – 11:00 PM', maxLength: 80,
                  validator: (v) => (v ?? '').trim().isEmpty ? 'Please enter operating hours.' : null),
              const Text('Estimated preparation time', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              gap4,
              DropdownButtonFormField<String>(
                initialValue: _prep,
                isExpanded: true,
                items: [for (final p in prepOptions) DropdownMenuItem(value: p, child: Text(p))],
                onChanged: (v) => setState(() => _prep = v ?? _prep),
              ),
            ]),
          ),
          gap12,
          SectionCard(
            title: 'Delivery arrangements',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Delivery available', style: TextStyle(fontWeight: FontWeight.w700)),
                value: _delivery,
                onChanged: (v) => setState(() => _delivery = v),
              ),
              LabeledField(
                label: 'Delivery fee (RM)',
                controller: _fee,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                validator: (v) => Money.parseToSen(v ?? '') == null ? 'Enter an amount like 2.00' : null,
              ),
              LabeledField(label: 'Delivery service area', controller: _areas, maxLines: 2, maxLength: 200),
            ]),
          ),
          gap12,
          SectionCard(
            title: 'Pickup',
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Self-pickup available', style: TextStyle(fontWeight: FontWeight.w700)),
                value: _pickupOn,
                onChanged: (v) => setState(() => _pickupOn = v),
              ),
              LabeledField(label: 'Pickup location', controller: _pickup, maxLength: 200,
                  validator: (v) => _pickupOn && (v ?? '').trim().isEmpty ? 'Please enter the pickup location.' : null),
            ]),
          ),
          gap12,
          SectionCard(
            title: 'Announcement',
            child: LabeledField(
              label: 'Shown on the customer home page (optional)',
              controller: _announcement,
              hint: 'e.g. We are open today! Fresh lokching while stocks last.',
              maxLines: 2,
              maxLength: 300,
            ),
          ),
          gap16,
          FilledButton(
            onPressed: _saving ? null : () => _save(s),
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Save changes'),
          ),
        ]),
      ),
    ]);
  }
}
