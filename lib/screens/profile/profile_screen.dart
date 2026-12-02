import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/history_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../budget/budget_screen.dart';
import '../expiry/expiry_tracker_screen.dart';
import '../meal_planner/meal_planner_screen.dart';
import '../recipes/favorites_screen.dart';
import '../settings/settings_screen.dart';
import '../stats/waste_stats_screen.dart';
import 'cooking_history_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final inventory = context.watch<InventoryProvider>();
    final favorites = context.watch<FavoritesProvider>();
    final history = context.watch<HistoryProvider>();
    final profile = auth.profile;
    final name = profile?.name ?? auth.user?.displayName ?? 'Friend';
    final email = profile?.email ?? auth.user?.email ?? '';
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => pushScreen(context, const SettingsScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          AppCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.roseLight,
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: textTheme.headlineSmall?.copyWith(color: AppColors.roseDeep),
                  ),
                ),
                const SizedBox(width: AppSizes.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(email,
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      if (profile != null && profile.dietaryPreferences.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final d in profile.dietaryPreferences)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.sageLight,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(d,
                                    style: const TextStyle(fontSize: 11, color: AppColors.sageDeep)),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: profile == null
                      ? null
                      : () => pushScreen(context, EditProfileScreen(profile: profile)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Row(
            children: [
              _MiniStat(value: '${inventory.active.length}', label: 'In pantry'),
              _MiniStat(value: '${inventory.used.length}', label: 'Used'),
              _MiniStat(value: '${history.entries.length}', label: 'Cooked'),
              _MiniStat(value: '${favorites.ids.length}', label: 'Favorites'),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _MenuTile(
                  icon: Icons.favorite_border_rounded,
                  label: 'Favorite recipes',
                  onTap: () => pushScreen(context, const FavoritesScreen()),
                ),
                _MenuTile(
                  icon: Icons.history_rounded,
                  label: 'Cooking history',
                  onTap: () => pushScreen(context, const CookingHistoryScreen()),
                ),
                _MenuTile(
                  icon: Icons.calendar_month_outlined,
                  label: 'Meal planner',
                  onTap: () => pushScreen(context, const MealPlannerScreen()),
                ),
                _MenuTile(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Budget',
                  onTap: () => pushScreen(context, const BudgetScreen()),
                ),
                _MenuTile(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Expiry tracker',
                  onTap: () => pushScreen(context, const ExpiryTrackerScreen()),
                ),
                _MenuTile(
                  icon: Icons.eco_outlined,
                  label: 'Food waste stats',
                  onTap: () => pushScreen(context, const WasteStatsScreen()),
                ),
                _MenuTile(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () => pushScreen(context, const SettingsScreen()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          OutlinedButton.icon(
            onPressed: () => signOutWithConfirm(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.expired,
              side: const BorderSide(color: AppColors.expired),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for confirmation, returns to the root screen, then signs out.
Future<void> signOutWithConfirm(BuildContext context) async {
  final ok = await ConfirmDialog.show(
    context,
    title: 'Log out?',
    message: 'You can sign back in any time. Your data is safely stored in your account.',
    confirmLabel: 'Log out',
    isDestructive: true,
  );
  if (!ok || !context.mounted) return;
  final auth = context.read<AuthProvider>();
  context.read<NavigationProvider>().goTo(NavigationProvider.home);
  Navigator.of(context).popUntil((r) => r.isFirst);
  await auth.signOut();
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.roseDeep)),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.roseDeep),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
