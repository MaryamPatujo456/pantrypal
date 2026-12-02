import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../models/recipe_match.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../providers/settings_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/charts.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/ingredient_widgets.dart';
import '../../widgets/pantry_logo.dart';
import '../../widgets/recipe_widgets.dart';
import '../../widgets/section_header.dart';
import '../budget/budget_screen.dart';
import '../expiry/expiry_tracker_screen.dart';
import '../inventory/add_edit_ingredient_screen.dart';
import '../inventory/ingredient_details_screen.dart';
import '../meal_planner/meal_planner_screen.dart';
import '../recipes/favorites_screen.dart';
import '../recipes/recipe_details_screen.dart';
import '../stats/waste_stats_screen.dart';

/// Home dashboard: greeting, kitchen overview, cooking suggestions.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final inventory = context.watch<InventoryProvider>();
    final recipes = context.watch<RecipeProvider>();
    final settings = context.watch<SettingsProvider>();
    final nav = context.read<NavigationProvider>();

    final matches = recipes.matchAll(inventory.active, settings.normalizedStaples);
    final suggestions = matches
        .where((m) => m.level != MatchLevel.needShopping)
        .take(8)
        .toList();
    final recipeOfDay = recipes.recipeOfTheDay;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => recipes.load(),
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.pagePadding),
            children: [
              // Greeting
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_greeting()}, ${auth.displayName} 👋',
                            style: textTheme.headlineSmall),
                        const SizedBox(height: AppSizes.xs),
                        Text(AppDateUtils.formatFull(DateTime.now()),
                            style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  const PantryLogo(size: 48),
                ],
              ),
              const SizedBox(height: AppSizes.lg),

              // Kitchen overview
              Row(
                children: [
                  Expanded(
                    child: StatTile(
                      label: 'Available',
                      value: '${inventory.active.length - inventory.expired.length}',
                      icon: Icons.kitchen_rounded,
                      color: AppColors.sageDeep,
                      background: AppColors.sageLight,
                      onTap: () => nav.goTo(NavigationProvider.pantry),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Expiring soon',
                      value: '${inventory.expiringSoon.length}',
                      icon: Icons.schedule_rounded,
                      color: AppColors.expiringSoon,
                      background: AppColors.expiringSoonLight,
                      onTap: () => pushScreen(context, const ExpiryTrackerScreen(initialTab: 1)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatTile(
                      label: 'Expired',
                      value: '${inventory.expired.length}',
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.expired,
                      background: AppColors.expiredLight,
                      onTap: () => pushScreen(context, const ExpiryTrackerScreen(initialTab: 0)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.lg),

              // What can I cook today?
              _CookTodayCard(
                readyCount: matches.where((m) => m.level == MatchLevel.ready).length,
                onTap: () => nav.goTo(NavigationProvider.recipes),
              ),
              const SizedBox(height: AppSizes.md),
              if (recipes.isLoading)
                const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
              else if (suggestions.isEmpty)
                AppCard(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.restaurant_menu_rounded,
                    title: inventory.active.isEmpty
                        ? 'Add ingredients to get ideas'
                        : 'Almost there!',
                    message: inventory.active.isEmpty
                        ? 'Tell PantryPal what is in your kitchen and we will suggest recipes you can cook right now.'
                        : 'No recipe is within 2 ingredients yet. Add a few more items, or browse all recipes.',
                    actionLabel: inventory.active.isEmpty ? 'Add Ingredient' : null,
                    onAction: inventory.active.isEmpty
                        ? () => pushScreen(context, const AddEditIngredientScreen())
                        : null,
                  ),
                )
              else
                SizedBox(
                  height: 224,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: suggestions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => RecipeCard(
                      width: 170,
                      recipe: suggestions[i].recipe,
                      match: suggestions[i],
                      onTap: () => pushScreen(
                          context, RecipeDetailsScreen(recipeId: suggestions[i].recipe.id)),
                    ),
                  ),
                ),
              const SizedBox(height: AppSizes.lg),

              // Quick actions
              const SectionHeader(title: 'Quick actions'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.95,
                children: [
                  _QuickAction(
                    icon: Icons.add_rounded,
                    label: 'Add item',
                    color: AppColors.roseDeep,
                    onTap: () => pushScreen(context, const AddEditIngredientScreen()),
                  ),
                  _QuickAction(
                    icon: Icons.hourglass_bottom_rounded,
                    label: 'Expiry',
                    color: AppColors.expiringSoon,
                    onTap: () => pushScreen(context, const ExpiryTrackerScreen()),
                  ),
                  _QuickAction(
                    icon: Icons.calendar_month_rounded,
                    label: 'Meal plan',
                    color: AppColors.sageDeep,
                    onTap: () => pushScreen(context, const MealPlannerScreen()),
                  ),
                  _QuickAction(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Budget',
                    color: AppColors.beigeDeep,
                    onTap: () => pushScreen(context, const BudgetScreen()),
                  ),
                  _QuickAction(
                    icon: Icons.eco_rounded,
                    label: 'Waste stats',
                    color: AppColors.fresh,
                    onTap: () => pushScreen(context, const WasteStatsScreen()),
                  ),
                  _QuickAction(
                    icon: Icons.favorite_rounded,
                    label: 'Favorites',
                    color: AppColors.rose,
                    onTap: () => pushScreen(context, const FavoritesScreen()),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.lg),

              // Recipe of the day
              if (recipeOfDay != null) ...[
                const SectionHeader(title: 'Recipe of the day'),
                AppCard(
                  padding: EdgeInsets.zero,
                  onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: recipeOfDay.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RecipeImage(recipe: recipeOfDay, height: 150, radius: 0),
                      Padding(
                        padding: const EdgeInsets.all(AppSizes.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(recipeOfDay.name, style: textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(
                              recipeOfDay.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                            ),
                            const SizedBox(height: 8),
                            Wrap(spacing: 12, children: [
                              InfoPill(
                                  icon: Icons.schedule_rounded,
                                  text: '${recipeOfDay.totalMinutes} min'),
                              InfoPill(
                                  icon: Icons.signal_cellular_alt_rounded,
                                  text: recipeOfDay.difficulty),
                              InfoPill(
                                  icon: Icons.people_outline_rounded,
                                  text: '${recipeOfDay.servings} servings'),
                            ]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.lg),
              ],

              // Recently added
              SectionHeader(
                title: 'Recently added',
                actionLabel: inventory.active.isEmpty ? null : 'See all',
                onAction: () => nav.goTo(NavigationProvider.pantry),
              ),
              if (inventory.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (inventory.recentlyAdded.isEmpty)
                AppCard(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.kitchen_rounded,
                    title: 'Your kitchen is empty',
                    message: 'Add your first ingredient to start tracking freshness.',
                    actionLabel: 'Add Ingredient',
                    onAction: () => pushScreen(context, const AddEditIngredientScreen()),
                  ),
                )
              else
                ...inventory.recentlyAdded.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: IngredientCard(
                      ingredient: item,
                      warningDays: inventory.warningDays,
                      onTap: () =>
                          pushScreen(context, IngredientDetailsScreen(ingredientId: item.id)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CookTodayCard extends StatelessWidget {
  const _CookTodayCard({required this.readyCount, required this.onTap});

  final int readyCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('What Can I Cook Today?',
                        style: textTheme.titleLarge?.copyWith(color: AppColors.roseDeep)),
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      readyCount == 0
                          ? 'Recipes matched to the ingredients in your pantry.'
                          : 'You can cook $readyCount recipe${readyCount == 1 ? '' : 's'} right now with what you have!',
                      style: textTheme.bodyMedium?.copyWith(height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.restaurant_rounded, size: 32, color: AppColors.roseDeep),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
