import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../logic/unit_converter.dart';
import '../../models/ingredient.dart';
import '../../providers/inventory_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/recipe_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/expiry_badge.dart';
import '../../widgets/ingredient_widgets.dart';
import '../../widgets/primary_button.dart';
import 'add_edit_ingredient_screen.dart';

/// Full information about one pantry item, with actions.
class IngredientDetailsScreen extends StatelessWidget {
  const IngredientDetailsScreen({super.key, required this.ingredientId});

  final String ingredientId;

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<InventoryProvider>();
    final item = inventory.byId(ingredientId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Item not found',
            message: 'This ingredient may have been deleted.',
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final category = AppConstants.categoryByName(item.category);
    final status = item.expiryStatus(inventory.warningDays);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (item.isActive)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => pushScreen(context, AddEditIngredientScreen(existing: item)),
            ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, item),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          Center(child: IngredientAvatar(ingredient: item, size: 130)),
          const SizedBox(height: AppSizes.md),
          Center(child: Text(item.name, style: textTheme.headlineSmall, textAlign: TextAlign.center)),
          const SizedBox(height: 4),
          Center(
            child: Text('${category.emoji} ${category.name}',
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted)),
          ),
          const SizedBox(height: AppSizes.md),
          Center(
            child: item.isActive
                ? ExpiryBadge(daysLeft: item.daysUntilExpiry, status: status, long: true)
                : Chip(
                    label: Text(item.status == IngredientStatus.used ? 'Used ✓' : 'Discarded'),
                  ),
          ),
          const SizedBox(height: AppSizes.lg),
          AppCard(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.scale_outlined,
                  label: 'Quantity',
                  value: '${UnitConverter.format(item.quantity)} ${item.unit}',
                ),
                _InfoRow(
                  icon: IngredientCard.locationIcon(item.storageLocation),
                  label: 'Stored in',
                  value: item.storageLocation,
                ),
                _InfoRow(
                  icon: Icons.shopping_bag_outlined,
                  label: 'Purchased',
                  value: item.purchaseDate == null
                      ? 'Not set'
                      : AppDateUtils.formatShort(item.purchaseDate!),
                ),
                _InfoRow(
                  icon: Icons.event_outlined,
                  label: 'Expires',
                  value: AppDateUtils.formatShort(item.expiryDate),
                ),
                _InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'Estimated price',
                  value: item.estimatedPrice > 0 ? formatMoney(item.estimatedPrice) : 'Not set',
                ),
                if (item.usedAt != null && !item.isActive)
                  _InfoRow(
                    icon: Icons.check_circle_outline_rounded,
                    label: item.status == IngredientStatus.used ? 'Used on' : 'Discarded on',
                    value: AppDateUtils.formatShort(item.usedAt!),
                  ),
              ],
            ),
          ),
          if (item.notes != null) ...[
            const SizedBox(height: AppSizes.md),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notes_rounded, color: AppColors.textMuted),
                  const SizedBox(width: 12),
                  Expanded(child: Text(item.notes!)),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSizes.lg),
          if (item.isActive) ...[
            PrimaryButton(
              label: 'Mark as Used',
              icon: Icons.check_rounded,
              onPressed: () => _setStatus(context, item, IngredientStatus.used),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Find Recipes With This',
              icon: Icons.menu_book_outlined,
              onPressed: () {
                context.read<RecipeProvider>().setQuery(item.normalizedName);
                context.read<NavigationProvider>().goTo(NavigationProvider.recipes);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _setStatus(context, item, IngredientStatus.discarded),
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(item.isExpired ? 'It went bad - discard it' : 'Discard (thrown away)'),
              style: TextButton.styleFrom(foregroundColor: AppColors.expired),
            ),
          ] else
            SecondaryButton(
              label: 'Restore to Pantry',
              icon: Icons.undo_rounded,
              onPressed: () => _setStatus(context, item, IngredientStatus.active),
            ),
        ],
      ),
    );
  }

  Future<void> _setStatus(BuildContext context, Ingredient item, IngredientStatus status) async {
    if (status == IngredientStatus.discarded) {
      final ok = await ConfirmDialog.show(
        context,
        title: 'Discard ${item.name}?',
        message: 'It will be counted as food waste in your statistics.',
        confirmLabel: 'Discard',
        isDestructive: true,
      );
      if (!ok || !context.mounted) return;
    }
    final error = await context.read<InventoryProvider>().setStatus(item, status);
    if (!context.mounted) return;
    if (error != null) {
      showSnack(context, error, isError: true);
      return;
    }
    final msg = switch (status) {
      IngredientStatus.used => 'Great! ${item.name} marked as used 🎉',
      IngredientStatus.discarded => '${item.name} discarded',
      IngredientStatus.active => '${item.name} restored to your pantry',
    };
    showSnack(context, msg);
    if (status != IngredientStatus.active) Navigator.of(context).pop();
  }

  Future<void> _delete(BuildContext context, Ingredient item) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Delete ${item.name}?',
      message: 'This permanently removes the item and its history. '
          'To keep your waste statistics accurate, use "Mark as Used" or "Discard" instead.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !context.mounted) return;
    final navigator = Navigator.of(context);
    final error = await context.read<InventoryProvider>().delete(item);
    if (!context.mounted) return;
    if (error != null) {
      showSnack(context, error, isError: true);
    } else {
      showSnack(context, '${item.name} deleted');
      navigator.pop();
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
