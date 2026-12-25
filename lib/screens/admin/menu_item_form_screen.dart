import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/line_note.dart';
import '../../models/menu_category.dart';
import '../../models/menu_item.dart';
import '../../state/admin_data.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/firebase_errors.dart';
import '../../utils/money.dart';
import '../../utils/validators.dart';
import '../../widgets/admin_ui.dart';
import '../../widgets/customer_ui.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/product_image.dart';
import '../../widgets/states.dart';

/// Photos in assets/images/menu/ (add your files there, then list them here).
const bundledPhotos = <String, String>{
  '': 'No photo',
  'potato_spring.jpg': 'Potato Spring',
  'loaded_fries.jpg': 'Loaded Fries',
  'blue_lemon_sparkle.jpg': 'Blue Lemon Sparkle',
  'strawberry_sparkle.jpg': 'Strawberry Sparkle',
  'berry_soda.jpg': 'Berry Soda',
  'apple_spark.jpg': 'Apple Spark',
};

/// Add / edit a menu item – FR-09, FR-10.
class MenuItemFormScreen extends StatefulWidget {
  const MenuItemFormScreen({super.key, this.itemId, this.markAvailable = false});

  /// null = add a new item.
  final String? itemId;

  /// Opened with "Mark available": the operator only has to enter the quantity.
  final bool markAvailable;

  @override
  State<MenuItemFormScreen> createState() => _MenuItemFormScreenState();
}

class _MenuItemFormScreenState extends State<MenuItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  final _description = TextEditingController();
  final _ingredients = TextEditingController();
  final _stockFocus = FocusNode();
  MenuCategory _category = MenuCategory.lokching;
  List<String> _choices = [];
  String _photo = '';
  String _link = '';
  bool _active = true;
  bool _featured = false;
  bool _more = false;
  bool _loaded = false;
  bool _saving = false;
  MenuItem? _original;

  bool get _isNew => widget.itemId == null;

  @override
  void dispose() {
    for (final c in [_name, _price, _stock, _description, _ingredients]) {
      c.dispose();
    }
    _stockFocus.dispose();
    super.dispose();
  }

  void _fill(MenuItem m) {
    _original = m;
    _name.text = m.name;
    _price.text = Money.format(m.priceSen).substring(2); // "4", not "4.00"
    _stock.text = m.stock?.toString() ?? '';
    _description.text = m.description;
    _ingredients.text = m.ingredients;
    _category = m.category;
    _choices = [...m.choices];
    _photo = m.imageAsset;
    _link = m.imageUrl;
    _active = m.visible;
    _featured = m.featured;
    _loaded = true;
    if (widget.markAvailable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _stockFocus.requestFocus();
        _stock.selection = TextSelection(baseOffset: 0, extentOffset: _stock.text.length);
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Please check the red text.', error: true);
      return;
    }
    final stock = int.tryParse(_stock.text.trim());
    final item = MenuItem(
      id: _original?.id ?? '',
      name: _name.text.trim(),
      category: _category,
      description: _description.text.trim(),
      priceSen: Money.parseToSen(_price.text)!,
      imageAsset: _photo,
      imageUrl: _link,
      // A quantity above 0 makes the item available. Without a quantity only
      // "Mark available" does.
      available: (stock ?? 0) > 0 || widget.markAvailable || (_original?.available ?? true),
      visible: _active,
      featured: _featured,
      stock: stock,
      sortOrder: _original?.sortOrder ?? 0,
      isDemo: _original?.isDemo ?? false,
      choices: _choices,
      ingredients: _ingredients.text.trim(),
    );
    setState(() => _saving = true);
    try {
      await context.read<AdminData>().repo.saveMenuItem(item, isNew: _isNew);
      if (!mounted) return;
      showMessage(context, _isNew ? '${item.name} is added to the menu.' : '${item.name} is saved. Customers see it now.');
      context.go('/admin/menu');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final m = _original!;
    final yes = await confirmDanger(
      context,
      title: 'Delete ${m.name}?',
      message: 'You cannot get it back. To hide it for a while, turn off Active instead.',
      yes: 'Yes, delete',
      no: 'No, keep it',
    );
    if (!yes || !mounted) return;
    setState(() => _saving = true);
    try {
      await context.read<AdminData>().repo.deleteMenuItem(m.id);
      if (!mounted) return;
      showMessage(context, '${m.name} is deleted.');
      context.go('/admin/menu');
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _newCategory(List<MenuCategory> known) async {
    final name = await askText(
      context,
      title: 'New category',
      label: 'Category name',
      hint: 'Example: Pasta',
      helper: 'It becomes a new tab on the menu when it has at least one item.',
      confirm: 'Add category',
      check: (t) => t.isEmpty
          ? 'Please enter a name.'
          : t.length > MenuCategory.maxLength
              ? 'Please use at most ${MenuCategory.maxLength} letters.'
              : t.toLowerCase() == 'all'
                  ? 'Please use another name.'
                  : null,
    );
    if (name == null || !mounted) return;
    final typed = MenuCategory.fromId(name);
    // "pasta" selects the category "Pasta" that is already there.
    setState(() => _category = known.firstWhere((c) => c == typed, orElse: () => typed));
  }

  Future<void> _newChoice() async {
    final text = await askText(
      context,
      title: 'New choice',
      label: 'Choice',
      hint: 'Example: No cheese',
      helper: 'Use 2 or 3 words, so it is easy to read on the order.',
      confirm: 'Add choice',
      check: (t) => t.isEmpty
          ? 'Please enter a choice.'
          : t.length > LineNote.maxChoiceLength
              ? 'Please use at most ${LineNote.maxChoiceLength} letters.'
              : !LineNote.isValidChoice(t)
                  ? 'Please do not use a comma.'
                  : _choices.any((c) => c.toLowerCase() == t.toLowerCase())
                      ? 'This choice is already there.'
                      : null,
    );
    if (text != null && mounted) setState(() => _choices.add(text));
  }

  Future<void> _changePhoto() async {
    final picked = await showPopup<(String, String)>(context, (_) => _PhotoPopup(photo: _photo, link: _link));
    if (picked == null || !mounted) return;
    setState(() {
      _photo = picked.$1;
      _link = picked.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AdminData>();
    final wait = waitingFor(data);
    if (wait != null) return wait;
    void back() => context.go('/admin/menu');
    if (!_isNew && !_loaded) {
      final m = data.menuItem(widget.itemId!);
      if (m == null) {
        return AdminPage(backLabel: 'Back to menu', onBack: back, children: const [
          EmptyView(icon: Icons.search_off, title: 'Item not found', message: 'It may be deleted.'),
        ]);
      }
      _fill(m);
    }
    final categories = MenuCategory.all([...data.menu.map((m) => m.category), _category]);

    return AdminPage(backLabel: 'Back to menu', onBack: back, children: [
      AdminTitle(_isNew ? 'Add item' : 'Edit item'),
      Form(
        key: _formKey,
        child: AdminColumns(leftWidth: 300, left: [_photoCard()], right: [_details(categories)]),
      ),
    ]);
  }

  Widget _photoCard() => CustomerCard(children: [
        const Text('Photo', style: adminStrong),
        SizedBox(
          height: 240,
          child: ProductImage(
            name: _name.text, category: _category, imageAsset: _photo, imageUrl: _link,
            aspectRatio: 266 / 240, radius: 10,
          ),
        ),
        OutlinedButton(style: bigOutlined, onPressed: _changePhoto, child: const Text('Change photo')),
      ]);

  Widget _details(List<MenuCategory> categories) => CustomerCard(gap: 16, children: [
        SwitchBox(
          title: _active ? 'Active' : 'Not active',
          subtitle: _active ? 'Customers can see this item' : 'Hidden from the customer menu',
          value: _active,
          onChanged: (v) => setState(() => _active = v),
        ),
        CustomerField(label: 'Name', controller: _name, hint: 'Example: Potato Spring', maxLength: 60,
            validator: (v) => Validators.required(v, 'Name', max: 60)),
        _group('Category', [
          for (final c in categories)
            PillButton(label: c.label, selected: c == _category, onPressed: () => setState(() => _category = c)),
          PillButton(label: '+ New category', dashed: true, onPressed: () => _newCategory(categories)),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: CustomerField(
                label: 'Price (RM)',
                controller: _price,
                hint: 'Example: 2.50',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                validator: (v) {
                  final sen = Money.parseToSen(v ?? '');
                  if (sen == null) return 'Enter a price like 2.50.';
                  if (sen <= 0) return 'The price must be more than RM0.';
                  if (sen > 100000) return 'The price can be at most RM1000.';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: CustomerField(
                label: 'Quantity',
                controller: _stock,
                focusNode: _stockFocus,
                hint: 'Not counted',
                keyboardType: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            widget.markAvailable
                ? 'Enter how many you have now, then tap Save.'
                : 'When the quantity is 0, the menu shows Sold out.',
            style: widget.markAvailable ? adminSmall.copyWith(color: AppColors.text, fontWeight: FontWeight.w600) : adminSmall,
          ),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _group('Choices for customers', [
            for (final c in _choices)
              Semantics(
                button: true,
                label: 'Remove $c',
                excludeSemantics: true,
                onTap: () => setState(() => _choices.remove(c)),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.sage,
                    minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => setState(() => _choices.remove(c)),
                  child: Text('$c ×'),
                ),
              ),
            if (_choices.length < LineNote.maxChoicesPerItem)
              PillButton(label: '+ Add choice', dashed: true, onPressed: _newChoice),
          ]),
          const SizedBox(height: 6),
          const Text('Customers tap these when they order. Tap × to remove one.', style: adminSmall),
        ]),
        CustomerField(label: 'Description', controller: _description, hint: '', tall: true, maxLength: 300),
        CustomerField(label: 'Ingredients', controller: _ingredients, hint: 'List from Santai Bites', tall: true, maxLength: 300),
        MoreSection(title: 'More options', open: _more, onToggle: () => setState(() => _more = !_more), children: [
          SwitchBox(title: 'Show in Best sellers', value: _featured, onChanged: (v) => setState(() => _featured = v)),
          OutlinedButton(onPressed: _changePhoto, child: const Text('Image file or link')),
        ]),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(44, 54),
            textStyle: const TextStyle(fontFamily: 'Fredoka', fontSize: 19, fontWeight: FontWeight.w600),
          ),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
        if (!_isNew)
          Center(
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.red,
                minimumSize: const Size(44, 44),
                textStyle: const TextStyle(
                    fontFamily: 'Fredoka', fontSize: 15, fontWeight: FontWeight.w400, decoration: TextDecoration.underline),
              ),
              onPressed: _saving ? null : _delete,
              child: const Text('Delete this item'),
            ),
          ),
      ]);

  Widget _group(String label, List<Widget> buttons) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ExcludeSemantics(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: buttons),
        ]),
      );
}

/// Choose one of the photos in the app, or give a link. Nothing is uploaded.
class _PhotoPopup extends StatefulWidget {
  const _PhotoPopup({required this.photo, required this.link});
  final String photo;
  final String link;

  @override
  State<_PhotoPopup> createState() => _PhotoPopupState();
}

class _PhotoPopupState extends State<_PhotoPopup> {
  final _form = GlobalKey<FormState>();
  late final _link = TextEditingController(text: widget.link);
  late String _photo = widget.photo;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Popup(title: 'Change photo', children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in {if (!bundledPhotos.containsKey(_photo)) _photo: _photo, ...bundledPhotos}.entries)
              PillButton(label: e.value, selected: e.key == _photo, onPressed: () => setState(() => _photo = e.key)),
          ]),
          CustomerField(
            label: 'Or image link',
            controller: _link,
            hint: 'https://…',
            helper: 'Used only when "No photo" is chosen above.',
            keyboardType: TextInputType.url,
            maxLength: 500,
            validator: (v) {
              final t = (v ?? '').trim();
              return t.isEmpty || t.startsWith('https://') ? null : 'The link must start with https://';
            },
          ),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) Navigator.pop(context, (_photo, _link.text.trim()));
            },
            child: const Text('Use this photo'),
          ),
          OutlinedButton(style: bigOutlined, onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ]),
      );
}
