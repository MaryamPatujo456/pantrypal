import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../models/recipe.dart';
import '../../models/recipe_match.dart';
import '../../providers/grocery_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/meal_plan_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/charts.dart';
import '../../widgets/confirm_dialog.dart';
import '../budget/budget_screen.dart';
import '../recipes/recipe_details_screen.dart';
import 'recipe_picker_sheet.dart';

/// Weekly planner: breakfast, lunch and dinner for each day, with costs.
class MealPlannerScreen extends StatelessWidget {
  const MealPlannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<MealPlanProvider>();
    final weekEnd = AppDateUtils.addDays(planner.weekStart, 6);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Planner'),
        actions: [
          IconButton(
            tooltip: 'Budget',
            icon: const Icon(Icons.account_balance_wallet_outlined),
            onPressed: () => pushScreen(context, const BudgetScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 32),
        children: [
          // Week selector
          Row(
            children: [
              IconButton(
                tooltip: 'Previous week',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => planner.changeWeek(-1),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${AppDateUtils.formatDayMonth(planner.weekStart)} – ${AppDateUtils.formatDayMonth(weekEnd)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(planner.isCurrentWeek ? 'This week' : 'Week of ${AppDateUtils.formatShort(planner.weekStart)}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Next week',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => planner.changeWeek(1),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Budget summary
          AppCard(
            onTap: () => pushScreen(context, const BudgetScreen()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Planned this week',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                    const Spacer(),
                    Text('Budget ${formatMoney(planner.weeklyBudget)}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(formatMoney(planner.plannedCost),
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                BudgetProgressBar(value: planner.plannedCost, max: planner.weeklyBudget),
                const SizedBox(height: 6),
                Text(
                  planner.remaining >= 0
                      ? '${formatMoney(planner.remaining)} left · ${planner.plannedMealCount}/21 meals planned'
                      : '${formatMoney(-planner.remaining)} over budget',
                  style: TextStyle(
                    fontSize: 12,
                    color: planner.remaining >= 0 ? AppColors.textMuted : AppColors.expired,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _autoFill(context),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: const Text('Suggest meals', overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _addWeekToGrocery(context),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                  label: const Text('Shopping list', overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(AppStrings.costDisclaimer,
              style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
          const SizedBox(height: AppSizes.md),

          if (planner.isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            for (var day = 0; day < 7; day++) _DayCard(day: day),
        ],
      ),
    );
  }

  Future<void> _autoFill(BuildContext context) async {
    final planner = context.read<MealPlanProvider>();
    final recipes = context.read<RecipeProvider>();
    final inventory = context.read<InventoryProvider>();
    final staples = context.read<SettingsProvider>().normalizedStaples;

    if (planner.plannedMealCount >= 21) {
      showSnack(context, 'Every meal this week is already planned.');
      return;
    }
    final ok = await ConfirmDialog.show(
      context,
      title: 'Suggest affordable meals?',
      message: 'PantryPal will fill the empty slots with budget-friendly recipes, '
          'favouring ones you can cook with what is already in your pantry.',
      confirmLabel: 'Suggest',
    );
    if (!ok || !context.mounted) return;
    final added = await planner.autoFill(recipes.matchAll(inventory.active, staples));
    if (!context.mounted) return;
    showSnack(
      context,
      added < 0 ? 'Could not save the plan. Please try again.' : 'Added $added meals to your plan ✨',
      isError: added < 0,
    );
  }

  Future<void> _addWeekToGrocery(BuildContext context) async {
    final planner = context.read<MealPlanProvider>();
    final recipes = context.read<RecipeProvider>();
    final inventory = context.read<InventoryProvider>();
    final staples = context.read<SettingsProvider>().normalizedStaples;
    final grocery = context.read<GroceryProvider>();

    final missing = <String, RecipeIngredientWithRecipe>{};
    for (final slot in planner.plan.slots.values) {
      final recipe = recipes.byId(slot.recipeId);
      if (recipe == null) continue;
      final RecipeMatch m = recipes.matchFor(recipe, inventory.active, staples);
      for (final ing in m.missing) {
        missing.putIfAbsent(ing.normalizedName, () => RecipeIngredientWithRecipe(ing, recipe));
      }
    }
    if (missing.isEmpty) {
      showSnack(context, planner.plan.slots.isEmpty
          ? 'Plan some meals first.'
          : 'You already have everything for this week\'s meals!');
      return;
    }
    final added = await grocery.addRecipeIngredients(missing.values.map((e) => e.ingredient).toList());
    if (!context.mounted) return;
    showSnack(
      context,
      added < 0
          ? 'Could not update the grocery list.'
          : added == 0
              ? 'Those items are already on your grocery list'
              : 'Added $added items for this week to your grocery list 🛒',
      isError: added < 0,
    );
  }
}

/// Small helper pairing an ingredient with its recipe.
class RecipeIngredientWithRecipe {
  RecipeIngredientWithRecipe(this.ingredient, this.recipe);

  final RecipeIngredient ingredient;
  final Recipe recipe;
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});

  final int day;

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<MealPlanProvider>();
    final date = planner.dateFor(day);
    final isToday = AppDateUtils.dateOnly(date) == AppDateUtils.today();
    final dayCost = planner.plan.costForDay(day);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      color: isToday ? const Color(0xFFFFFBF8) : AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${AppConstants.weekDays[day]}, ${AppDateUtils.formatDayMonth(date)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (isToday) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.roseLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Today',
                      style: TextStyle(
                          color: AppColors.roseDeep, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ],
              const Spacer(),
              if (dayCost > 0)
                Text(formatMoney(dayCost),
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 4),
          for (final slot in AppConstants.mealSlots) _SlotTile(day: day, slot: slot),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.day, required this.slot});

  final int day;
  final String slot;

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<MealPlanProvider>();
    final meal = planner.plan.slotFor(day, slot);
    final label = AppConstants.mealSlotLabels[slot]!;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => meal == null ? _pick(context) : _options(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ),
            if (meal == null)
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.add_circle_outline_rounded, size: 18, color: AppColors.rose),
                    SizedBox(width: 6),
                    Text('Add meal', style: TextStyle(color: AppColors.roseDeep)),
                  ],
                ),
              )
            else ...[
              Text(meal.emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(meal.recipeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
              Text(formatMoney(meal.estimatedCost),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final planner = context.read<MealPlanProvider>();
    final recipe = await showRecipePicker(context, slot: slot);
    if (recipe == null || !context.mounted) return;
    final error = await planner.setSlot(day, slot, recipe, recipe.estimatedCost);
    if (error != null && context.mounted) showSnack(context, error, isError: true);
  }

  Future<void> _options(BuildContext context) async {
    final planner = context.read<MealPlanProvider>();
    final meal = planner.plan.slotFor(day, slot)!;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(meal.recipeName, style: Theme.of(context).textTheme.titleMedium),
              subtitle: Text('Estimated cost ${formatMoney(meal.estimatedCost)}'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('View recipe'),
              onTap: () => Navigator.pop(ctx, 'view'),
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz_rounded),
              title: const Text('Change recipe'),
              onTap: () => Navigator.pop(ctx, 'change'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Adjust cost estimate'),
              onTap: () => Navigator.pop(ctx, 'cost'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: const Text('Remove from plan'),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    String? error;
    switch (action) {
      case 'view':
        pushScreen(context, RecipeDetailsScreen(recipeId: meal.recipeId));
      case 'change':
        await _pick(context);
      case 'cost':
        final cost = await showNumberDialog(
          context,
          title: 'Adjust cost',
          initial: meal.estimatedCost,
          suffix: AppConstants.currency,
          helper: 'Update the estimate to match local prices or your portion size.',
        );
        if (cost != null) error = await planner.updateSlotCost(day, slot, cost);
      case 'remove':
        error = await planner.clearSlot(day, slot);
    }
    if (error != null && context.mounted) showSnack(context, error, isError: true);
  }
}
