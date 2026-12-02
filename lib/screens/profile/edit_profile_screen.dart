import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(text: widget.profile.name);
  late final TextEditingController _budget =
      TextEditingController(text: widget.profile.weeklyBudget.round().toString());
  late final Set<String> _diet = {...widget.profile.dietaryPreferences};
  late final Set<String> _categories = {...widget.profile.preferredCategories};

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final updated = widget.profile.copyWith(
      name: _name.text.trim(),
      dietaryPreferences: _diet.toList(),
      preferredCategories: _categories.toList(),
      weeklyBudget: double.parse(_budget.text.trim()),
    );
    final error = await context.read<AuthProvider>().updateProfile(updated);
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error, isError: true);
    } else {
      showSnack(context, 'Profile updated');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().isBusy;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            AppTextField(
              label: 'Full name',
              controller: _name,
              prefixIcon: Icons.person_outline_rounded,
              textCapitalization: TextCapitalization.words,
              validator: Validators.name,
            ),
            const SizedBox(height: AppSizes.md),
            AppTextField(
              label: 'Default weekly food budget',
              controller: _budget,
              prefixIcon: Icons.account_balance_wallet_outlined,
              suffixText: AppConstants.currency,
              keyboardType: TextInputType.number,
              validator: (v) => Validators.positiveNumber(v, field: 'Budget'),
            ),
            const SizedBox(height: AppSizes.lg),
            Text('Dietary preferences', style: textTheme.titleMedium),
            const Text('Used by the "Fits my diet" recipe filter.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in AppConstants.dietaryOptions)
                  FilterChip(
                    label: Text(d),
                    selected: _diet.contains(d),
                    onSelected: (sel) => setState(() => sel ? _diet.add(d) : _diet.remove(d)),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.lg),
            Text('Favourite meal types', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in AppConstants.recipeCategories)
                  FilterChip(
                    label: Text(c),
                    selected: _categories.contains(c),
                    onSelected: (sel) =>
                        setState(() => sel ? _categories.add(c) : _categories.remove(c)),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.xl),
            PrimaryButton(label: 'Save Profile', isLoading: busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
