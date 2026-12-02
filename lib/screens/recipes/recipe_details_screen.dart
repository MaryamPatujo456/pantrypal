import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../logic/name_normalizer.dart';
import '../../models/ingredient.dart';
import '../../models/recipe.dart';
import '../../models/recipe_match.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/grocery_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/meal_plan_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/recipe_widgets.dart';
import 'substitution_screen.dart';

/// Full recipe: ingredients checked against the pantry, steps, actions.
class RecipeDetailsScreen extends StatelessWidget {
  const RecipeDetailsScreen({super.key, required this.recipeId});

  final String recipeId;

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final recipe = recipes.byId(recipeId);

    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: EmptyState(
            icon: Icons.menu_book_outlined,
            title: 'Recipe not found',
            message: 'This recipe is no longer available.',
          ),
        ),
      );
    }

    final match = recipes.matchFor(recipe, inventory.active, settings.normalizedStaples);
    final isFav = favorites.isFavorite(recipe.id);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: AppColors.cream,
            actions: [
              IconButton(
                tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
                icon: Icon(isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: isFav ? AppColors.rose : null),
                onPressed: () async {
                  final error = await favorites.toggle(recipe.id);
                  if (!context.mounted) return;
                  showSnack(
                    context,
                    error ?? (isFav ? 'Removed from favorites' : 'Saved to favorites ❤️'),
                    isError: error != null,
                  );
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: RecipeImage(recipe: recipe, height: 300, radius: 0, emojiSize: 96),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            sliver: SliverList.list(
              children: [
                Text(recipe.name, style: textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text('${recipe.cuisine} · ${recipe.category}',
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSizes.md),
                Text(recipe.description, style: textTheme.bodyMedium?.copyWith(height: 1.5)),
                const SizedBox(height: AppSizes.md),
                _InfoStrip(recipe: recipe),
                const SizedBox(height: AppSizes.md),
                _MatchSummary(match: match),
                const SizedBox(height: AppSizes.lg),
                Text('Ingredients', style: textTheme.titleLarge),
                Text('For ${recipe.servings} servings',
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted)),
                const SizedBox(height: AppSizes.sm),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      for (final ing in recipe.ingredients)
                        _IngredientRow(recipe: recipe, ingredient: ing, match: match),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.md),
                if (match.missing.isNotEmpty) ...[
                  PrimaryButton(
                    label: 'Add ${match.missing.length} Missing to Grocery List',
                    icon: Icons.add_shopping_cart_rounded,
                    onPressed: () => _addMissing(context, match),
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    label: 'See Ingredient Substitutions',
                    icon: Icons.swap_horiz_rounded,
                    onPressed: () => pushScreen(context, SubstitutionScreen(recipeId: recipe.id)),
                  ),
                  const SizedBox(height: AppSizes.lg),
                ],
                Text('Method', style: textTheme.titleLarge),
                const SizedBox(height: AppSizes.sm),
                for (var i = 0; i < recipe.steps.length; i++) _StepTile(index: i, text: recipe.steps[i]),
                const SizedBox(height: AppSizes.lg),
                PrimaryButton(
                  label: 'I Cooked This!',
                  icon: Icons.restaurant_rounded,
                  onPressed: () => _cooked(context, recipe, match),
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  label: 'Add to Meal Plan',
                  icon: Icons.calendar_month_rounded,
                  onPressed: () => _addToPlan(context, recipe),
                ),
                const SizedBox(height: AppSizes.xl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addMissing(BuildContext context, RecipeMatch match) async {
    final added = await context.read<GroceryProvider>().addRecipeIngredients(
          match.missing,
          recipeId: match.recipe.id,
          recipeName: match.recipe.name,
        );
    if (!context.mounted) return;
    if (added < 0) {
      showSnack(context, 'Could not update the grocery list. Please try again.', isError: true);
    } else if (added == 0) {
      showSnack(context, 'These items are already on your grocery list');
    } else {
      showSnack(context, 'Added $added item${added == 1 ? '' : 's'} to your grocery list 🛒');
    }
  }

  Future<void> _cooked(BuildContext context, Recipe recipe, RecipeMatch match) async {
    final inventory = context.read<InventoryProvider>();
    final history = context.read<HistoryProvider>();
    final staples = context.read<SettingsProvider>().normalizedStaples;

    // Pantry items this recipe used (excluding staples such as salt).
    final candidates = <Ingredient>[];
    for (final ri in match.available) {
      if (staples.any((s) => NameNormalizer.matches(s, ri.normalizedName))) continue;
      for (final p in inventory.active) {
        if (!p.isExpired &&
            NameNormalizer.matches(p.normalizedName, ri.normalizedName) &&
            !candidates.contains(p)) {
          candidates.add(p);
        }
      }
    }

    final selected = await showDialog<List<Ingredient>>(
      context: context,
      builder: (_) => _CookedDialog(candidates: candidates),
    );
    if (selected == null || !context.mounted) return;

    final error1 = await inventory.markManyUsed(selected);
    final error2 = await history.logCooked(recipe, selected.map((i) => i.name).toList());
    if (!context.mounted) return;
    final error = error1 ?? error2;
    showSnack(
      context,
      error ?? 'Enjoy your ${recipe.name}! Added to your cooking history 🍽️',
      isError: error != null,
    );
  }

  Future<void> _addToPlan(BuildContext context, Recipe recipe) async {
    final planner = context.read<MealPlanProvider>();
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => _PlanPickerDialog(recipe: recipe, planner: planner),
    );
    if (result == null || !context.mounted) return;
    final error = await planner.setSlot(result.$1, result.$2, recipe, recipe.estimatedCost);
    if (!context.mounted) return;
    showSnack(
      context,
      error ??
          'Planned for ${AppConstants.weekDays[result.$1]} ${AppConstants.mealSlotLabels[result.$2]!.toLowerCase()}',
      isError: error != null,
    );
  }
}

class _InfoStrip extends StatelessWidget {
  const _InfoStrip({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    Widget item(IconData icon, String value, String label) => Expanded(
          child: Column(
            children: [
              Icon(icon, color: AppColors.roseDeep, size: 22),
              const SizedBox(height: 4),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        );
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Row(
        children: [
          item(Icons.timer_outlined, '${recipe.prepMinutes} min', 'Prep'),
          item(Icons.local_fire_department_outlined, '${recipe.cookMinutes} min', 'Cook'),
          item(Icons.signal_cellular_alt_rounded, recipe.difficulty, 'Level'),
          item(Icons.payments_outlined, formatMoney(recipe.estimatedCost), 'Est. cost'),
        ],
      ),
    );
  }
}

class _MatchSummary extends StatelessWidget {
  const _MatchSummary({required this.match});

  final RecipeMatch match;

  @override
  Widget build(BuildContext context) {
    final percent = (match.matchPercent * 100).round();
    final (Color color, Color bg, String text) = switch (match.level) {
      MatchLevel.ready => (AppColors.fresh, AppColors.freshLight, 'You have everything you need!'),
      MatchLevel.almost => (
          AppColors.expiringSoon,
          AppColors.expiringSoonLight,
          'Almost there: missing ${match.missing.length} ingredient${match.missing.length == 1 ? '' : 's'}'
        ),
      MatchLevel.needShopping => (
          AppColors.roseDeep,
          AppColors.roseLight,
          'You need ${match.missing.length} more ingredients'
        ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppSizes.radiusMd)),
      child: Row(
        children: [
          SizedBox(
            width: 46,
            height: 46,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: match.matchPercent,
                  strokeWidth: 5,
                  color: color,
                  backgroundColor: AppColors.white,
                ),
                Text('$percent%',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
                if (match.missing.isNotEmpty)
                  Text('Cost to buy missing items: ~${formatMoney(match.costToBuy)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.recipe, required this.ingredient, required this.match});

  final Recipe recipe;
  final RecipeIngredient ingredient;
  final RecipeMatch match;

  @override
  Widget build(BuildContext context) {
    final available = match.isAvailable(ingredient);
    final low = match.lowQuantity.contains(ingredient);
    final missing = match.missing.contains(ingredient);
    final engine = context.read<RecipeProvider>().substitutions;
    final canSwap = missing && engine.hasRulesFor(ingredient.normalizedName, recipe);

    final IconData icon;
    final Color color;
    if (available) {
      icon = low ? Icons.error_outline_rounded : Icons.check_circle_rounded;
      color = low ? AppColors.expiringSoon : AppColors.fresh;
    } else if (missing) {
      icon = Icons.cancel_outlined;
      color = AppColors.expired;
    } else {
      icon = Icons.radio_button_unchecked_rounded; // optional & not in pantry
      color = AppColors.textMuted;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ingredient.optional ? '${ingredient.name} (optional)' : ingredient.name,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  low ? '${ingredient.amountText} · you may need more' : ingredient.amountText,
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          if (canSwap)
            TextButton(
              onPressed: () => pushScreen(
                context,
                SubstitutionScreen(recipeId: recipe.id, focusIngredient: ingredient.normalizedName),
              ),
              child: const Text('Swap'),
            ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.index, required this.text});

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.roseLight, shape: BoxShape.circle),
            child: Text('${index + 1}',
                style: const TextStyle(color: AppColors.roseDeep, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(text, style: const TextStyle(height: 1.5)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lets the user choose which pantry items were used up.
class _CookedDialog extends StatefulWidget {
  const _CookedDialog({required this.candidates});

  final List<Ingredient> candidates;

  @override
  State<_CookedDialog> createState() => _CookedDialogState();
}

class _CookedDialogState extends State<_CookedDialog> {
  late final Set<Ingredient> _selected = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nice cooking! 👩‍🍳'),
      content: SizedBox(
        width: double.maxFinite,
        child: widget.candidates.isEmpty
            ? const Text('This will be added to your cooking history.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Did you use up any of these? Ticked items are marked as used.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final item in widget.candidates)
                          CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _selected.contains(item),
                            title: Text(item.name),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                _selected.add(item);
                              } else {
                                _selected.remove(item);
                              }
                            }),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _selected.toList()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Choose a day and meal for the recipe in the currently viewed planner week.
class _PlanPickerDialog extends StatefulWidget {
  const _PlanPickerDialog({required this.recipe, required this.planner});

  final Recipe recipe;
  final MealPlanProvider planner;

  @override
  State<_PlanPickerDialog> createState() => _PlanPickerDialogState();
}

class _PlanPickerDialogState extends State<_PlanPickerDialog> {
  late int _day = widget.planner.isCurrentWeek ? DateTime.now().weekday - 1 : 0;
  late String _slot = AppConstants.slotCategories.entries
      .firstWhere((e) => e.value.contains(widget.recipe.category),
          orElse: () => const MapEntry('dinner', []))
      .key;

  @override
  Widget build(BuildContext context) {
    final taken = widget.planner.plan.slotFor(_day, _slot);
    return AlertDialog(
      title: const Text('Add to meal plan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Day', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < 7; i++)
                ChoiceChip(
                  label: Text(AppConstants.weekDays[i]),
                  selected: _day == i,
                  onSelected: (_) => setState(() => _day = i),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Meal', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final s in AppConstants.mealSlots)
                ChoiceChip(
                  label: Text(AppConstants.mealSlotLabels[s]!),
                  selected: _slot == s,
                  onSelected: (_) => setState(() => _slot = s),
                ),
            ],
          ),
          if (taken != null) ...[
            const SizedBox(height: 12),
            Text('This will replace ${taken.recipeName}.',
                style: const TextStyle(color: AppColors.expiringSoon, fontSize: 13)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, (_day, _slot)),
          child: const Text('Add'),
        ),
      ],
    );
  }
}
