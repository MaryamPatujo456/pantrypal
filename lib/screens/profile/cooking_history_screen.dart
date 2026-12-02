import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_sizes.dart';
import '../../models/cooking_history_entry.dart';
import '../../providers/history_provider.dart';
import '../../utils/app_date_utils.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_view.dart';
import '../recipes/recipe_details_screen.dart';

class CookingHistoryScreen extends StatelessWidget {
  const CookingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final history = context.watch<HistoryProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cooking History')),
      body: Builder(builder: (context) {
        if (history.isLoading) return const LoadingView();
        if (history.entries.isEmpty) {
          return const Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: Icons.history_rounded,
                title: 'Nothing cooked yet',
                message: 'Tap "I Cooked This!" on a recipe to build your cooking history.',
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          itemCount: history.entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _HistoryTile(entry: history.entries[i]),
        );
      }),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry});

  final CookingHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => pushScreen(context, RecipeDetailsScreen(recipeId: entry.recipeId)),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.beige,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(entry.emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.recipeName, style: Theme.of(context).textTheme.titleMedium),
                Text(AppDateUtils.formatShort(entry.cookedAt),
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                if (entry.ingredientsUsed.isNotEmpty)
                  Text('Used: ${entry.ingredientsUsed.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.sageDeep)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete entry',
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted),
            onPressed: () async {
              final ok = await ConfirmDialog.show(
                context,
                title: 'Delete this entry?',
                message: 'It will be removed from your cooking history.',
                confirmLabel: 'Delete',
                isDestructive: true,
              );
              if (!ok || !context.mounted) return;
              final error = await context.read<HistoryProvider>().delete(entry.id);
              if (error != null && context.mounted) showSnack(context, error, isError: true);
            },
          ),
        ],
      ),
    );
  }
}
