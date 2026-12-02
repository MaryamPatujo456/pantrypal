import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/ingredient_catalog.dart';
import '../../logic/name_normalizer.dart';
import '../../logic/unit_converter.dart';
import '../../models/grocery_item.dart';
import '../../providers/grocery_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

/// Bottom sheet to add a new grocery item or edit an existing one.
Future<void> showGroceryItemSheet(BuildContext context, {GroceryItem? existing}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: _GroceryItemForm(existing: existing),
    ),
  );
}

class _GroceryItemForm extends StatefulWidget {
  const _GroceryItemForm({this.existing});

  final GroceryItem? existing;

  @override
  State<_GroceryItemForm> createState() => _GroceryItemFormState();
}

class _GroceryItemFormState extends State<_GroceryItemForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _qty;
  late final TextEditingController _price;
  late String _unit;
  late String _category;
  bool _categoryTouched = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _qty = TextEditingController(text: e == null ? '1' : UnitConverter.format(e.quantity));
    _price = TextEditingController(
        text: e == null || e.estimatedPrice == 0 ? '' : e.estimatedPrice.round().toString());
    _unit = e?.unit ?? 'pcs';
    _category = e?.category ?? 'Other';
    _categoryTouched = e != null;
  }

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final grocery = context.read<GroceryProvider>();
    final e = widget.existing;
    final name = _name.text.trim();
    final qty = double.parse(_qty.text.trim());
    final price = double.tryParse(_price.text.trim()) ?? 0;
    final error = e == null
        ? await grocery.add(name: name, quantity: qty, unit: _unit, category: _category, price: price)
        : await grocery.update(GroceryItem(
            id: e.id,
            name: name,
            normalizedName: NameNormalizer.normalize(name),
            quantity: qty,
            unit: _unit,
            category: _category,
            isPurchased: e.isPurchased,
            estimatedPrice: price,
            sourceRecipeId: e.sourceRecipeId,
            sourceRecipeName: e.sourceRecipeName,
            createdAt: e.createdAt,
            purchasedAt: e.purchasedAt,
          ));
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showSnack(context, error, isError: true);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, AppSizes.lg),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.existing == null ? 'Add grocery item' : 'Edit grocery item',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSizes.md),
            AppTextField(
              label: 'Item name',
              controller: _name,
              prefixIcon: Icons.shopping_basket_outlined,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (v) {
                if (_categoryTouched) return;
                final cat = IngredientCatalog.categoryFor(NameNormalizer.normalize(v));
                if (cat != _category) setState(() => _category = cat);
              },
              validator: (v) => Validators.requiredField(v, field: 'Item name'),
            ),
            const SizedBox(height: AppSizes.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: AppTextField(
                    label: 'Quantity',
                    controller: _qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) => Validators.positiveNumber(v, field: 'Quantity'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    initialValue: _unit,
                    decoration: const InputDecoration(labelText: 'Unit'),
                    items: AppConstants.units
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) => setState(() => _unit = v ?? _unit),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.md),
            DropdownButtonFormField<String>(
              key: ValueKey(_category),
              initialValue: _category,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Category'),
              items: AppConstants.categories
                  .map((c) => DropdownMenuItem(value: c.name, child: Text('${c.emoji}  ${c.name}')))
                  .toList(),
              onChanged: (v) => setState(() {
                _category = v ?? _category;
                _categoryTouched = true;
              }),
            ),
            const SizedBox(height: AppSizes.md),
            AppTextField(
              label: 'Estimated price (optional)',
              controller: _price,
              suffixText: AppConstants.currency,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => Validators.nonNegativeNumber(v, field: 'Price'),
            ),
            const SizedBox(height: AppSizes.lg),
            PrimaryButton(
              label: widget.existing == null ? 'Add to List' : 'Save',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
