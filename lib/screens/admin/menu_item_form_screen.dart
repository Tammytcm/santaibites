import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/inputs.dart';
import '../../widgets/layout.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Photos bundled in assets/images/menu/ (add your files there, then list them here).
const bundledPhotos = <String, String>{
  '': 'No photo (drawn placeholder)',
  'original_lokching.jpg': 'Original lokching',
  'spicy_chicken_skewers.jpg': 'Chicken skewers',
  'sausage_lokching.jpg': 'Sausage lokching',
  'loaded_curly_fries.jpg': 'Curly fries',
  'cheesy_potato_wedges.jpg': 'Potato wedges',
  'classic_mojito.jpg': 'Classic mojito',
  'strawberry_mojito.jpg': 'Strawberry mojito',
};

/// Add / edit menu item (Figure 13) – FR-09, FR-10.
class MenuItemFormScreen extends StatefulWidget {
  const MenuItemFormScreen({super.key, this.itemId});

  /// null = add a new item.
  final String? itemId;

  @override
  State<MenuItemFormScreen> createState() => _MenuItemFormScreenState();
}

class _MenuItemFormScreenState extends State<MenuItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _stock = TextEditingController();
  final _imageUrl = TextEditingController();
  final _sortOrder = TextEditingController(text: '0');
  MenuCategory _category = MenuCategory.lokching;
  String _photo = '';
  bool _available = true;
  bool _visible = true;
  bool _featured = false;
  bool _loaded = false;
  bool _saving = false;
  MenuItem? _original;

  bool get _isNew => widget.itemId == null;

  @override
  void dispose() {
    for (final c in [_name, _price, _description, _stock, _imageUrl, _sortOrder]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(MenuItem m) {
    _original = m;
    _name.text = m.name;
    _price.text = Money.plain(m.priceSen);
    _description.text = m.description;
    _stock.text = m.stock?.toString() ?? '';
    _imageUrl.text = m.imageUrl;
    _sortOrder.text = m.sortOrder.toString();
    _category = m.category;
    _photo = bundledPhotos.containsKey(m.imageAsset) ? m.imageAsset : '';
    _available = m.available;
    _visible = m.visible;
    _featured = m.featured;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Please fix the highlighted fields.', error: true);
      return;
    }
    final item = MenuItem(
      id: _original?.id ?? '',
      name: _name.text.trim(),
      category: _category,
      description: _description.text.trim(),
      priceSen: Money.parseToSen(_price.text)!,
      imageAsset: _photo,
      imageUrl: _imageUrl.text.trim(),
      available: _available,
      visible: _visible,
      featured: _featured,
      stock: _stock.text.trim().isEmpty ? null : int.parse(_stock.text.trim()),
      sortOrder: int.tryParse(_sortOrder.text.trim()) ?? 0,
      isDemo: _original?.isDemo ?? false,
      // No fields for these on this form yet: keep what is stored.
      choices: _original?.choices ?? const [],
      ingredients: _original?.ingredients ?? '',
    );
    setState(() => _saving = true);
    try {
      await context.read<AdminData>().repo.saveMenuItem(item, isNew: _isNew);
      if (!mounted) return;
      showMessage(context, _isNew ? '${item.name} added to the menu.' : '${item.name} saved. Customers see the change now.');
      context.go('/admin/menu');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    final dirty = _original == null
        ? _name.text.isNotEmpty || _price.text.isNotEmpty
        : _name.text.trim() != _original!.name || _price.text != Money.plain(_original!.priceSen);
    if (dirty) {
      final leave = await confirmAction(context,
          title: 'Discard changes?', message: 'Your changes to this item have not been saved.', confirmLabel: 'Discard', danger: true);
      if (!leave) return;
    }
    if (mounted) context.go('/admin/menu');
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    if (data.loading) return const LoadingView();
    if (!_isNew && !_loaded) {
      final m = data.menuItem(widget.itemId!);
      if (m == null) {
        return const EmptyView(icon: Icons.search_off, title: 'Item not found', message: 'It may have been deleted (demo data).');
      }
      _fill(m);
      _loaded = true;
    }
    final price = Money.parseToSen(_price.text);

    return PageBody(maxWidth: 720, children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(onPressed: _cancel, icon: const Icon(Icons.arrow_back, size: 18), label: const Text('Back to menu')),
      ),
      PageHeader(
        eyebrow: 'Menu management',
        title: _isNew ? 'Add menu item' : 'Edit menu item',
        subtitle: 'Set a clear name, photo, price and current availability.',
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              LabeledField(label: 'Item name', required: true, controller: _name, maxLength: 60,
                  validator: (v) => Validators.required(v, 'Item name', max: 60)),
              ResponsiveGrid(minItemWidth: 220, children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Category *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  gap4,
                  DropdownButtonFormField<MenuCategory>(
                    initialValue: _category,
                    isExpanded: true,
                    items: [for (final c in MenuCategory.all([...data.menu.map((m) => m.category), _category])) DropdownMenuItem(value: c, child: Text(c.label))],
                    onChanged: (v) => setState(() => _category = v ?? _category),
                  ),
                ]),
                LabeledField(
                  label: 'Price (RM)',
                  required: true,
                  controller: _price,
                  hint: 'e.g. 2.50',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    final sen = Money.parseToSen(v ?? '');
                    if (sen == null) return 'Enter a price like 2.50';
                    if (sen <= 0) return 'Price must be more than RM 0.00';
                    if (sen > 100000) return 'Price looks too high (max RM 1000)';
                    return null;
                  },
                ),
              ]),
              if (price != null && _original != null && price != _original!.priceSen)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Price change: ${Money.format(_original!.priceSen)} → ${Money.format(price)}. Existing orders keep their original price.',
                    style: const TextStyle(color: AppColors.warning, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              LabeledField(label: 'Description', required: true, controller: _description, maxLines: 3, maxLength: 300,
                  validator: (v) => Validators.required(v, 'Description', max: 300)),
              ResponsiveGrid(minItemWidth: 220, children: [
                LabeledField(
                  label: 'Stock quantity',
                  controller: _stock,
                  hint: 'Leave empty if not tracked',
                  helper: 'Deducted when you accept an order. 0 = sold out.',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return null;
                    final n = int.tryParse(v!.trim());
                    if (n == null || n < 0 || n > 9999) return 'Enter a whole number 0–9999';
                    return null;
                  },
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Product photo', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  gap4,
                  DropdownButtonFormField<String>(
                    initialValue: _photo,
                    isExpanded: true,
                    items: [for (final e in bundledPhotos.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) => setState(() => _photo = v ?? ''),
                  ),
                ]),
              ]),
              LabeledField(
                label: 'Or image link (https://…)',
                controller: _imageUrl,
                hint: 'Optional – used only when no bundled photo is chosen',
                onChanged: (_) => setState(() {}),
                validator: (v) {
                  final t = (v ?? '').trim();
                  if (t.isEmpty) return null;
                  if (!t.startsWith('https://')) return 'Link must start with https://';
                  if (t.length > 500) return 'Link is too long';
                  return null;
                },
              ),
              ProductImage(
                name: _name.text, category: _category, imageAsset: _photo, imageUrl: _imageUrl.text.trim(),
                aspectRatio: 16 / 7, radius: 8,
              ),
              gap12,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Available to order', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Switch off when sold out.'),
                value: _available,
                onChanged: (v) => setState(() => _available = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Visible to customers', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Hide items you no longer sell (kept for order history).'),
                value: _visible,
                onChanged: (v) => setState(() => _visible = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Show under "Popular right now"', style: TextStyle(fontWeight: FontWeight.w700)),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
              ),
              LabeledField(
                label: 'Display order (lower first)',
                controller: _sortOrder,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: _saving ? null : _cancel, child: const Text('Cancel'))),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Save item'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}
