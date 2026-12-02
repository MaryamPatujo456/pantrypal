import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_sizes.dart';
import 'primary_button.dart';

/// Friendly message shown when a list has no items yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final circle = compact ? 72.0 : 110.0;
    return Padding(
      padding: EdgeInsets.all(compact ? AppSizes.md : AppSizes.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: circle,
            height: circle,
            decoration: const BoxDecoration(color: AppColors.roseLight, shape: BoxShape.circle),
            child: Icon(icon, size: circle * 0.47, color: AppColors.roseDeep),
          ),
          SizedBox(height: compact ? AppSizes.md : AppSizes.lg),
          Text(title, textAlign: TextAlign.center, style: textTheme.titleMedium),
          const SizedBox(height: AppSizes.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted, height: 1.5),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSizes.lg),
            PrimaryButton(label: actionLabel!, onPressed: onAction, expanded: false),
          ],
        ],
      ),
    );
  }
}
