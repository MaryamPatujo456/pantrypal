import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/ingredient_catalog.dart';
import '../../logic/name_normalizer.dart';
import '../../logic/unit_converter.dart';
import '../../models/ingredient.dart';
import '../../providers/inventory_provider.dart';
import '../../services/image_storage_service.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/ingredient_widgets.dart';
import '../../widgets/primary_button.dart';

/// Add a new ingredient, or edit an existing one when [existing] is given.
class AddEditIngredientScreen extends StatefulWidget {
  const AddEditIngredientScreen({super.key, this.existing});

  final Ingredient? existing;

  @override
  State<AddEditIngredientScreen> createState() => _AddEditIngredientScreenState();
}

class _AddEditIngredientScreenState extends State<AddEditIngredientScreen> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController? _name; // owned by the Autocomplete field
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  late final TextEditingController _notes;

  late String _category;
  late String _unit;
  late String _location;
  DateTime? _purchaseDate;
  DateTime? _expiryDate;
  String? _imagePath;
  bool _categoryTouched = false;
  bool _expiryTouched = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _quantity = TextEditingController(text: e == null ? '1' : UnitConverter.format(e.quantity));
    _price = TextEditingController(
        text: e == null || e.estimatedPrice == 0 ? '' : e.estimatedPrice.round().toString());
    _notes = TextEditingController(text: e?.notes ?? '');
    _category = e?.category ?? 'Vegetables';
    _unit = e?.unit ?? 'pcs';
    _location = e?.storageLocation ?? 'Fridge';
    _purchaseDate = e?.purchaseDate ?? AppDateUtils.today();
    _expiryDate = e?.expiryDate;
    _imagePath = e?.imagePath;
    _categoryTouched = _isEdit;
    _expiryTouched = _isEdit;
  }

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _onNameChanged(String value) {
    if (_categoryTouched) return;
    final cat = IngredientCatalog.categoryFor(NameNormalizer.normalize(value));
    if (cat != 'Other' && cat != _category) _setCategory(cat, byUser: false);
  }

  void _setCategory(String cat, {required bool byUser}) {
    setState(() {
      _category = cat;
      if (byUser) _categoryTouched = true;
      // Suggest an expiry date based on the typical shelf life.
      if (!_expiryTouched) {
        final from = _purchaseDate ?? AppDateUtils.today();
        _expiryDate = AppDateUtils.addDays(from, AppConstants.categoryByName(cat).shelfLifeDays);
      }
      if (_location == 'Fridge' && cat == 'Frozen') _location = 'Freezer';
    });
  }

  Future<void> _pickDate({required bool expiry}) async {
    final now = AppDateUtils.today();
    final initial = expiry
        ? (_expiryDate ?? AppDateUtils.addDays(now, 7))
        : (_purchaseDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
      helpText: expiry ? 'Expiry date' : 'Purchase date',
    );
    if (picked == null) return;
    setState(() {
      if (expiry) {
        _expiryDate = picked;
        _expiryTouched = true;
      } else {
        _purchaseDate = picked;
      }
    });
  }

  Future<void> _pickImage() async {
    final images = context.read<ImageStorageService>();
    final source = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (_imagePath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                title: const Text('Remove photo'),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (source == null) return;
    if (source == 'remove') {
      setState(() => _imagePath = null);
      return;
    }
    try {
      final path = await images.pickAndSave(
        source == 'camera' ? ImageSource.camera : ImageSource.gallery,
      );
      if (path != null && mounted) setState(() => _imagePath = path);
    } catch (e) {
      if (mounted) showSnack(context, 'Could not get the photo. Please try again.', isError: true);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    if (_expiryDate == null) {
      showSnack(context, 'Please choose an expiry date', isError: true);
      return;
    }
    if (_purchaseDate != null && _expiryDate!.isBefore(_purchaseDate!)) {
      showSnack(context, 'Expiry date cannot be before the purchase date', isError: true);
      return;
    }
    if (!valid) return;

    setState(() => _saving = true);
    final inventory = context.read<InventoryProvider>();
    final name = _name!.text.trim();
    final now = DateTime.now();
    final e = widget.existing;
    final ingredient = Ingredient(
      id: e?.id ?? '',
      name: name,
      normalizedName: NameNormalizer.normalize(name),
      category: _category,
      quantity: double.parse(_quantity.text.trim()),
      unit: _unit,
      storageLocation: _location,
      purchaseDate: _purchaseDate,
      expiryDate: _expiryDate!,
      estimatedPrice: double.tryParse(_price.text.trim()) ?? 0,
      imagePath: _imagePath,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      status: e?.status ?? IngredientStatus.active,
      usedAt: e?.usedAt,
      createdAt: e?.createdAt ?? now,
      updatedAt: now,
    );

    final error = _isEdit
        ? await inventory.update(ingredient, previousImagePath: e!.imagePath)
        : await inventory.add(ingredient);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      showSnack(context, error, isError: true);
    } else {
      showSnack(context, _isEdit ? '$name updated' : '$name added to your pantry');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final previewIngredient = Ingredient(
      name: '',
      normalizedName: '',
      category: _category,
      quantity: 1,
      unit: _unit,
      storageLocation: _location,
      expiryDate: DateTime.now(),
      imagePath: _imagePath,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Ingredient' : 'Add Ingredient')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Stack(
                    children: [
                      IngredientAvatar(ingredient: previewIngredient, size: 104),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.rose,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 18, color: AppColors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text('Tap to add a photo (optional)',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted)),
              ),
              const SizedBox(height: AppSizes.lg),

              // Name with suggestions
              Autocomplete<String>(
                initialValue: TextEditingValue(text: widget.existing?.name ?? ''),
                optionsBuilder: (value) {
                  final q = value.text.trim().toLowerCase();
                  if (q.isEmpty) return const Iterable<String>.empty();
                  return IngredientCatalog.suggestions
                      .where((s) => s.toLowerCase().contains(q))
                      .take(6);
                },
                onSelected: (value) => _onNameChanged(value),
                fieldViewBuilder: (context, controller, focusNode, onSubmit) {
                  _name = controller;
                  return TextFormField(
                    controller: controller,
                    focusNode: focusNode,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    onChanged: _onNameChanged,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (v) {
                      final r = Validators.requiredField(v, field: 'Name');
                      if (r != null) return r;
                      if (v!.trim().length > 40) return 'Name is too long';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Ingredient name',
                      hintText: 'e.g. Tomatoes',
                      prefixIcon: Icon(Icons.local_grocery_store_outlined),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSizes.md),

              // Category
              DropdownButtonFormField<String>(
                key: ValueKey(_category), // rebuilds when the category is auto-selected
                initialValue: _category,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: AppConstants.categories
                    .map((c) => DropdownMenuItem(value: c.name, child: Text('${c.emoji}  ${c.name}')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) _setCategory(v, byUser: true);
                },
              ),
              const SizedBox(height: AppSizes.md),

              // Quantity + unit
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppTextField(
                      label: 'Quantity',
                      controller: _quantity,
                      prefixIcon: Icons.scale_outlined,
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
              const SizedBox(height: AppSizes.lg),

              // Storage location
              Text('Stored in', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: AppConstants.storageLocations
                    .map((loc) => ChoiceChip(
                          avatar: Icon(IngredientCard.locationIcon(loc), size: 16),
                          label: Text(loc),
                          selected: _location == loc,
                          onSelected: (_) => setState(() => _location = loc),
                        ))
                    .toList(),
              ),
              const SizedBox(height: AppSizes.lg),

              // Dates
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      label: 'Purchased',
                      date: _purchaseDate,
                      icon: Icons.shopping_bag_outlined,
                      onTap: () => _pickDate(expiry: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateField(
                      label: 'Expires *',
                      date: _expiryDate,
                      icon: Icons.event_outlined,
                      highlight: true,
                      onTap: () => _pickDate(expiry: true),
                    ),
                  ),
                ],
              ),
              if (!_expiryTouched && _expiryDate != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Suggested from typical shelf life. Tap to change.',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ),
              const SizedBox(height: AppSizes.md),

              AppTextField(
                label: 'Estimated price (optional)',
                controller: _price,
                prefixIcon: Icons.payments_outlined,
                suffixText: AppConstants.currency,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.nonNegativeNumber(v, field: 'Price'),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Text(
                  'Used to estimate how much money you save by not wasting food.',
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ),
              const SizedBox(height: AppSizes.md),
              AppTextField(
                label: 'Notes (optional)',
                controller: _notes,
                prefixIcon: Icons.notes_rounded,
                maxLines: 2,
                validator: (v) => (v?.length ?? 0) > 200 ? 'Keep notes under 200 characters' : null,
              ),
              const SizedBox(height: AppSizes.xl),
              PrimaryButton(
                label: _isEdit ? 'Save Changes' : 'Add to Pantry',
                icon: _isEdit ? Icons.check_rounded : Icons.add_rounded,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.icon,
    required this.onTap,
    this.highlight = false,
  });

  final String label;
  final DateTime? date;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: highlight ? AppColors.roseDeep : null),
        ),
        child: Text(
          date == null ? 'Choose' : AppDateUtils.formatShort(date!),
          style: TextStyle(color: date == null ? AppColors.textMuted : AppColors.textDark),
        ),
      ),
    );
  }
}
