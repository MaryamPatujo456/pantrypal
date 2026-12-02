import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Asks the user to confirm a destructive action. Returns true if confirmed.
class ConfirmDialog {
  ConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
            child: Text(cancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: isDestructive ? AppColors.error : AppColors.roseDeep,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

/// Simple dialog asking for a number (e.g. a cost or budget).
Future<double?> showNumberDialog(
  BuildContext context, {
  required String title,
  required double initial,
  String? helper,
  String suffix = '',
}) async {
  final controller = TextEditingController(text: initial.round().toString());
  final formKey = GlobalKey<FormState>();
  final result = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (helper != null) ...[
              Text(helper, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(prefixText: suffix.isEmpty ? null : '$suffix '),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n == null) return 'Enter a valid number';
                if (n < 0) return 'Cannot be negative';
                if (n > 10000000) return 'Too large';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.of(ctx).pop(double.parse(controller.text.trim()));
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  // The controller is not disposed here because the dialog may still be
  // animating closed; it is garbage-collected with the dialog.
  return result;
}
