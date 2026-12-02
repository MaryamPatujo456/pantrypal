import 'package:flutter/foundation.dart';

import '../logic/name_normalizer.dart';
import '../services/preferences_service.dart';

/// Device settings: expiry warning window, reminders, pantry staples.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._prefs);

  final PreferencesService _prefs;

  int get expiryWarningDays => _prefs.expiryWarningDays;
  bool get notificationsEnabled => _prefs.notificationsEnabled;
  int get reminderDaysBefore => _prefs.reminderDaysBefore;
  List<String> get staples => _prefs.staples;
  Set<String> get normalizedStaples => staples.map(NameNormalizer.normalize).toSet();

  Future<void> setExpiryWarningDays(int v) async {
    await _prefs.setExpiryWarningDays(v);
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool v) async {
    await _prefs.setNotificationsEnabled(v);
    notifyListeners();
  }

  Future<void> setReminderDaysBefore(int v) async {
    await _prefs.setReminderDaysBefore(v);
    notifyListeners();
  }

  Future<void> toggleStaple(String name, bool selected) async {
    final list = [...staples];
    if (selected && !list.contains(name)) list.add(name);
    if (!selected) list.remove(name);
    await _prefs.setStaples(list);
    notifyListeners();
  }
}
