import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/business_settings.dart';
import '../../models/business_status.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/opening_hours.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/business_status_panel.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/states.dart';

const prepTimeOptions = ['15 to 25 minutes', '25 to 35 minutes', '35 to 45 minutes'];

/// Open, paused or closed, the hours and the delivery – FR-03, FR-04, FR-08, FR-10.
class BusinessScreen extends StatefulWidget {
  const BusinessScreen({super.key});

  @override
  State<BusinessScreen> createState() => _BusinessScreenState();
}

class _BusinessScreenState extends State<BusinessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _fee = TextEditingController();
  final _areas = TextEditingController();
  final _message = TextEditingController();
  BusinessStatus _status = BusinessStatus.closed;
  String _prep = prepTimeOptions.first;
  bool _delivery = true;
  bool _pickup = true;
  bool _filled = false;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_from, _to, _fee, _areas, _message]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(BusinessSettings s) {
    final hours = OpeningHours.split(s.operatingHours);
    _from.text = hours?.$1 ?? '';
    _to.text = hours?.$2 ?? '';
    _fee.text = Money.plain(s.deliveryFeeSen);
    _areas.text = s.serviceAreas;
    _message.text = s.announcement;
    _status = s.status;
    // Older data can have "15–25 minutes".
    final prep = s.prepTime.replaceAll(RegExp(r'\s*[–-]\s*'), ' to ');
    _prep = prep.isEmpty ? prepTimeOptions.first : prep;
    _delivery = s.deliveryEnabled;
    _pickup = s.pickupEnabled;
    _filled = true;
  }

  static String? _checkTime(String? v) => OpeningHours.tidyTime(v ?? '') == null ? 'Write it like 4:00 PM.' : null;

  /// The settings as they are on the screen now.
  BusinessSettings _edited(BusinessSettings s) {
    final ok = _checkTime(_from.text) == null && _checkTime(_to.text) == null;
    return s.copyWith(
      status: _status,
      operatingHours: ok ? OpeningHours.join(_from.text, _to.text) : s.operatingHours,
      prepTime: _prep,
      deliveryEnabled: _delivery,
      pickupEnabled: _pickup,
      deliveryFeeSen: Money.parseToSen(_fee.text) ?? s.deliveryFeeSen,
      serviceAreas: _areas.text.trim(),
      announcement: _message.text.trim(),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Please check the red text.', error: true);
      return;
    }
    if (!_delivery && !_pickup) {
      showMessage(context, 'Turn on delivery or pick up. To stop all orders, choose Closed.', error: true);
      return;
    }
    final data = context.read<AdminData>();
    final updated = _edited(data.settings);
    setState(() => _saving = true);
    try {
      await data.repo.saveSettings(updated);
      if (!mounted) return;
      _from.text = OpeningHours.tidyTime(_from.text)!;
      _to.text = OpeningHours.tidyTime(_to.text)!;
      showMessage(context, 'Saved. Customers see it now.');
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
    if (data.error != null) return ErrorView(message: data.error!);
    final s = data.settings;
    if (!s.exists) return const AdminPage(children: [AdminTitle('Business'), SetupNotice()]);
    if (!_filled) _fill(s);
    final narrow = MediaQuery.sizeOf(context).width < 600;

    return Form(
      key: _formKey,
      child: AdminPage(children: [
        const AdminTitle('Business'),
        CustomerCard(title: 'Are you open?', children: [
          EqualGrid(columns: narrow ? 1 : 3, children: [
            for (final st in BusinessStatus.values)
              OptionBox(
                title: st.label,
                subtitle: switch (st) {
                  BusinessStatus.open => 'Customers can order',
                  BusinessStatus.paused => 'Stop new orders for a while',
                  BusinessStatus.closed => 'No orders',
                },
                selected: st == _status,
                onTap: () => setState(() => _status = st),
              ),
          ]),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: AppColors.sage, borderRadius: BorderRadius.circular(10)),
            child: Text.rich(TextSpan(text: 'Customers see: ', children: [
              TextSpan(text: BusinessStatusPanel.customersSee(_edited(s)), style: adminStrong),
            ])),
          ),
        ]),
        AdminColumns(left: [_hours(s)], right: [_deliveryCard()]),
        CustomerCard(title: 'Message to customers', children: [
          CustomerField(label: 'Shown on the home page', controller: _message, hint: 'Example: closing early today',
              tall: true, maxLength: 300),
        ]),
        FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving…' : 'Save changes')),
      ]),
    );
  }

  Widget _hours(BusinessSettings s) => CustomerCard(title: 'Hours and time', children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: CustomerField(label: 'Open from', controller: _from, hint: '4:00 PM', validator: _checkTime,
                onChanged: (_) => setState(() {})),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: CustomerField(label: 'Close at', controller: _to, hint: '11:00 PM', validator: _checkTime,
                onChanged: (_) => setState(() {})),
          ),
        ]),
        if (s.operatingHours.isNotEmpty && OpeningHours.split(s.operatingHours) == null)
          Text('Customers see now: ${s.operatingHours}', style: adminSmall),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const ExcludeSemantics(child: Text('Preparation duration', style: TextStyle(fontWeight: FontWeight.w500))),
          const SizedBox(height: 6),
          Semantics(
            label: 'Preparation duration',
            child: DropdownButtonFormField<String>(
              initialValue: _prep,
              isExpanded: true,
              style: Theme.of(context).textTheme.bodyMedium,
              items: [for (final p in {...prepTimeOptions, _prep}) DropdownMenuItem(value: p, child: Text(p))],
              onChanged: (v) => setState(() => _prep = v ?? _prep),
            ),
          ),
        ]),
      ]);

  Widget _deliveryCard() => CustomerCard(title: 'Delivery', children: [
        CustomerField(
          label: 'Delivery fee (RM)',
          controller: _fee,
          hint: '2.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          validator: (v) => Money.parseToSen(v ?? '') == null ? 'Enter an amount like 2.00.' : null,
        ),
        CustomerField(label: 'Delivery area', controller: _areas, hint: 'Example: Ghedup, Taman Sisiran', maxLength: 200),
        Column(children: [
          _smallSwitch('Offer delivery', _delivery, (v) => setState(() => _delivery = v)),
          _smallSwitch('Offer pick up', _pickup, (v) => setState(() => _pickup = v)),
        ]),
      ]);

  Widget _smallSwitch(String label, bool value, ValueChanged<bool> onChanged) => MergeSemantics(
        child: InkWell(
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(children: [
              Expanded(child: Text(label)),
              Transform.scale(scale: 0.8, child: Switch(value: value, onChanged: onChanged)),
            ]),
          ),
        ),
      );
}
