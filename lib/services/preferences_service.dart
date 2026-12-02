import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

/// Device-only settings (not synced to Firebase).
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboarding = 'onboarding_seen';
  static const _kWarningDays = 'expiry_warning_days';
  static const _kNotifications = 'notifications_enabled';
  static const _kReminderDays = 'reminder_days_before';
  static const _kStaples = 'pantry_staples';

  bool get hasSeenOnboarding => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingSeen() => _prefs.setBool(_kOnboarding, true);

  int get expiryWarningDays => _prefs.getInt(_kWarningDays) ?? 3;
  Future<void> setExpiryWarningDays(int v) => _prefs.setInt(_kWarningDays, v);

  bool get notificationsEnabled => _prefs.getBool(_kNotifications) ?? true;
  Future<void> setNotificationsEnabled(bool v) => _prefs.setBool(_kNotifications, v);

  int get reminderDaysBefore => _prefs.getInt(_kReminderDays) ?? 1;
  Future<void> setReminderDaysBefore(int v) => _prefs.setInt(_kReminderDays, v);

  List<String> get staples => _prefs.getStringList(_kStaples) ?? AppConstants.defaultStaples;
  Future<void> setStaples(List<String> v) => _prefs.setStringList(_kStaples, v);
}
