import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/meal_plan_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/charts.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/recipe_widgets.dart';
import '../../widgets/section_header.dart';
import '../meal_planner/meal_planner_screen.dart';
import '../recipes/recipe_details_screen.dart';

/// Weekly food budget: planned spending, daily breakdown, cheap ideas.
class BudgetScreen extends StatelessWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = context.watch<MealPlanProvider>();
    final recipes = context.watch<RecipeProvider>();
    final inventory = context.watch<InventoryProvider>();
    final settings = context.watch<SettingsProvider>();
    final textTheme = Theme.of(context).textTheme;

    final todayIndex = planner.isCurrentWeek ? DateTime.now().weekday - 1 : null;
    final bars = [
      for (var d = 0; d < 7; d++)
        BarDatum(label: AppConstants.weekDays[d], value: planner.plan.costForDay(d)),
    ];
    final cheapest = recipes.matchAll(inventory.active, settings.normalizedStaples)
      ..sort((a, b) => a.costToBuy.compareTo(b.costToBuy));
    final expensiveMeals = planner.plan.slots.entries.toList()
      ..sort((a, b) => b.value.estimatedCost.compareTo(a.value.estimatedCost));

    return Scaffold(
      appBar: AppBar(title: const Text('Budget')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          Text(
            'Week of ${AppDateUtils.formatShort(planner.weekStart)}',
            style: const TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Weekly budget',
                              style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                          Text(formatMoney(planner.weeklyBudget), style: textTheme.headlineSmall),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _editBudget(context),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.md),
                BudgetProgressBar(value: planner.plannedCost, max: planner.weeklyBudget),
                const SizedBox(height: AppSizes.md),
                Row(
                  children: [
                    _Figure(label: 'Planned', value: formatMoney(planner.plannedCost)),
                    _Figure(
                      label: planner.remaining >= 0 ? 'Remaining' : 'Over budget',
                      value: formatMoney(planner.remaining.abs()),
                      color: planner.remaining >= 0 ? AppColors.sageDeep : AppColors.expired,
                    ),
                    _Figure(label: 'Meals', value: '${planner.plannedMealCount}/21'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(AppStrings.costDisclaimer,
              style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          const SizedBox(height: AppSizes.lg),

          const SectionHeader(title: 'Planned spending by day'),
          AppCard(
            child: planner.plannedCost <= 0
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSizes.md),
                    child: Column(
                      children: [
                        const Text('No meals planned for this week yet.',
                            style: TextStyle(color: AppColors.textMuted)),
                        TextButton(
                          onPressed: () => pushScreen(context, const MealPlannerScreen()),
                          child: const Text('Open Meal Planner'),
                        ),
                      ],
                    ),
                  )
                : SimpleBarChart(
                    data: bars,
                    highlightIndex: todayIndex,
                    valueFormatter: (v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.round().toString(),
                  ),
          ),
          const SizedBox(height: AppSizes.lg),

          if (expensiveMeals.isNotEmpty) ...[
            const SectionHeader(title: 'Most expensive planned meals'),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final e in expensiveMeals.take(4))
                    ListTile(
                      leading: Text(e.value.emoji, style: const TextStyle(fontSize: 24)),
                      title: Text(e.value.recipeName),
                      subtitle: Text(_slotLabel(e.key)),
                      trailing: Text(formatMoney(e.value.estimatedCost),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.lg),
          ],

          const SectionHeader(title: 'Affordable ideas from your pantry'),
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Recipes with the lowest cost to buy missing ingredients.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          for (final m in cheapest.take(5))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RecipeListTile(
                recipe: m.recipe,
                match: m,
                subtitle: m.costToBuy == 0
                    ? 'Nothing to buy · meal ~${formatMoney(m.recipe.estimatedCost)}'
                    : 'To buy ~${formatMoney(m.costToBuy)}',
                onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: m.recipe.id)),
              ),
            ),
        ],
      ),
    );
  }

  static String _slotLabel(String key) {
    final parts = key.split('_');
    final day = int.tryParse(parts.first) ?? 0;
    final slot = parts.length > 1 ? parts[1] : '';
    return '${AppConstants.weekDays[day.clamp(0, 6)]} · ${AppConstants.mealSlotLabels[slot] ?? slot}';
  }

  Future<void> _editBudget(BuildContext context) async {
    final planner = context.read<MealPlanProvider>();
    final value = await showNumberDialog(
      context,
      title: 'Weekly food budget',
      initial: planner.weeklyBudget,
      suffix: AppConstants.currency,
      helper: 'How much do you want to spend on food this week?',
    );
    if (value == null || !context.mounted) return;
    if (value <= 0) {
      showSnack(context, 'Budget must be greater than 0', isError: true);
      return;
    }
    final error = await planner.setBudget(value);
    if (!context.mounted) return;
    showSnack(context, error ?? 'Budget updated', isError: error != null);
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}
