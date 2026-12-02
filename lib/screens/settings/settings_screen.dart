import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_constants.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/ui_helpers.dart';
import '../../widgets/app_card.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/pantry_logo.dart';
import '../profile/profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          Text('Expiry', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Mark items as "expiring soon" ${settings.expiryWarningDays} days before expiry'),
                Slider(
                  value: settings.expiryWarningDays.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 6,
                  label: '${settings.expiryWarningDays} days',
                  onChanged: (v) => settings.setExpiryWarningDays(v.round()),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Text('Reminders', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: settings.notificationsEnabled,
                  title: const Text('Expiry notifications'),
                  subtitle: const Text('Get a reminder before food expires'),
                  onChanged: (v) async {
                    if (v) await context.read<NotificationService>().requestPermission();
                    await settings.setNotificationsEnabled(v);
                  },
                ),
                if (settings.notificationsEnabled) ...[
                  ListTile(
                    title: const Text('Remind me'),
                    trailing: DropdownButton<int>(
                      value: settings.reminderDaysBefore,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('On the day')),
                        DropdownMenuItem(value: 1, child: Text('1 day before')),
                        DropdownMenuItem(value: 2, child: Text('2 days before')),
                        DropdownMenuItem(value: 3, child: Text('3 days before')),
                      ],
                      onChanged: (v) {
                        if (v != null) settings.setReminderDaysBefore(v);
                      },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('Send a test notification'),
                    onTap: () async {
                      final service = context.read<NotificationService>();
                      final granted = await service.requestPermission();
                      await service.showTestNotification();
                      if (!context.mounted) return;
                      if (!granted) {
                        showSnack(context,
                            'If nothing appeared, allow notifications for PantryPal in Android settings.');
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSizes.lg),
          Text('Pantry staples', style: textTheme.titleMedium),
          const Text(
            'Ingredients you always have. Recipes will not list them as missing.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in AppConstants.stapleOptions)
                FilterChip(
                  label: Text(s),
                  selected: settings.staples.contains(s),
                  onSelected: (sel) => settings.toggleStaple(s, sel),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.lg),
          Text('Account', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_reset_rounded),
                  title: const Text('Send password reset email'),
                  onTap: () async {
                    final auth = context.read<AuthProvider>();
                    final email = auth.user?.email;
                    if (email == null) return;
                    final ok = await ConfirmDialog.show(
                      context,
                      title: 'Reset password?',
                      message: 'We will email a reset link to $email.',
                      confirmLabel: 'Send',
                    );
                    if (!ok) return;
                    final error = await auth.sendPasswordReset(email);
                    if (!context.mounted) return;
                    showSnack(context, error ?? 'Reset link sent to $email', isError: error != null);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.expired),
                  title: const Text('Log out', style: TextStyle(color: AppColors.expired)),
                  onTap: () => signOutWithConfirm(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.xl),
          const Center(child: PantryLogo(size: 56)),
          const SizedBox(height: 8),
          const Center(
            child: Text('${AppStrings.appName} · version 1.0.0',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          const Center(
            child: Text(AppStrings.tagline,
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
