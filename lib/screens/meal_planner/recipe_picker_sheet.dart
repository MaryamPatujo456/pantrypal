import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../models/recipe.dart';
import '../../models/recipe_match.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/recipe_widgets.dart';

/// Lets the user pick a recipe for a meal slot. Suitable and affordable
/// recipes (based on what is already in the pantry) are listed first.
Future<Recipe?> showRecipePicker(BuildContext context, {required String slot}) {
  return showModalBottomSheet<Recipe>(
    context: context,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, controller) => _RecipePicker(slot: slot, controller: controller),
    ),
  );
}

class _RecipePicker extends StatefulWidget {
  const _RecipePicker({required this.slot, required this.controller});

  final String slot;
  final ScrollController controller;

  @override
  State<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<_RecipePicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final recipes = context.read<RecipeProvider>();
    final inventory = context.read<InventoryProvider>();
    final staples = context.read<SettingsProvider>().normalizedStaples;
    final suited = AppConstants.slotCategories[widget.slot]!;

    final matches = recipes.matchAll(inventory.active, staples).where((m) {
      if (_query.isEmpty) return true;
      return m.recipe.name.toLowerCase().contains(_query);
    }).toList()
      ..sort((a, b) {
        int rank(RecipeMatch m) {
          final idx = suited.indexOf(m.recipe.category);
          return idx < 0 ? 10 : idx;
        }

        final byCat = rank(a).compareTo(rank(b));
        if (byCat != 0) return byCat;
        return a.costToBuy.compareTo(b.costToBuy);
      });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose ${AppConstants.mealSlotLabels[widget.slot]!.toLowerCase()}',
                  style: Theme.of(context).textTheme.titleLarge),
              const Text('Sorted by best fit and lowest cost to buy',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search recipes',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: widget.controller,
            padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 4, AppSizes.pagePadding, 24),
            itemCount: matches.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final m = matches[i];
              return RecipeListTile(
                recipe: m.recipe,
                match: m,
                subtitle:
                    'Meal ~${formatMoney(m.recipe.estimatedCost)} · To buy ${formatMoney(m.costToBuy)}',
                trailing: const Icon(Icons.add_circle_outline_rounded, color: AppColors.rose),
                onTap: () => Navigator.pop(context, m.recipe),
              );
            },
          ),
        ),
      ],
    );
  }
}
