import 'dart:async';

import 'package:flutter/foundation.dart';

import '../logic/expiry_helper.dart';
import '../models/ingredient.dart';
import '../repositories/inventory_repository.dart';
import '../services/image_storage_service.dart';
import '../services/notification_service.dart';
import '../utils/error_messages.dart';
import 'settings_provider.dart';
import 'user_scoped_provider.dart';

/// The user's pantry, kept in sync with Firestore in real time.
class InventoryProvider extends UserScopedProvider {
  InventoryProvider(this._repo, this._notifications, this._images);

  final InventoryRepository _repo;
  final NotificationService _notifications;
  final ImageStorageService _images;

  StreamSubscription<List<Ingredient>>? _sub;
  List<Ingredient> _all = [];
  bool _loading = false;
  String? _error;
  bool _remindersSynced = false;

  int _warningDays = 3;
  bool _notificationsOn = true;
  int _reminderDays = 1;

  // ---- read-only state ----
  bool get isLoading => _loading;
  String? get error => _error;
  int get warningDays => _warningDays;

  List<Ingredient> get all => _all;
  List<Ingredient> get active => _all.where((i) => i.isActive).toList();
  List<Ingredient> get expired => active.where((i) => i.isExpired).toList()
    ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  List<Ingredient> get expiringSoon => active
      .where((i) => i.expiryStatus(_warningDays) == ExpiryStatus.expiringSoon)
      .toList()
    ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  List<Ingredient> get fresh => active
      .where((i) => i.expiryStatus(_warningDays) == ExpiryStatus.fresh)
      .toList()
    ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  List<Ingredient> get used => _all.where((i) => i.status == IngredientStatus.used).toList();
  List<Ingredient> get discarded =>
      _all.where((i) => i.status == IngredientStatus.discarded).toList();
  List<Ingredient> get recentlyAdded => active.take(5).toList();

  Ingredient? byId(String id) {
    for (final i in _all) {
      if (i.id == id) return i;
    }
    return null;
  }

  // ---- wiring ----
  void updateSettings(SettingsProvider settings) {
    final remindersChanged = settings.notificationsEnabled != _notificationsOn ||
        settings.reminderDaysBefore != _reminderDays;
    final warningChanged = settings.expiryWarningDays != _warningDays;
    _warningDays = settings.expiryWarningDays;
    _notificationsOn = settings.notificationsEnabled;
    _reminderDays = settings.reminderDaysBefore;
    if (remindersChanged && uid != null && _remindersSynced) {
      Future.microtask(rescheduleAll);
    }
    if (warningChanged) notifyLater();
  }

  @override
  void onUserChanged(String? uid) {
    _sub?.cancel();
    _all = [];
    _error = null;
    _remindersSynced = false;
    if (uid == null) {
      _loading = false;
      _notifications.cancelAll(); // signed out: remove this user's reminders
      return;
    }
    _loading = true;
    _sub = _repo.watchAll(uid).listen((items) {
      _all = items;
      _loading = false;
      _error = null;
      if (!_remindersSynced) {
        _remindersSynced = true;
        rescheduleAll(); // e.g. after reinstalling the app
      }
      notifyListeners();
    }, onError: (Object e) {
      _loading = false;
      _error = ErrorMessages.from(e);
      notifyListeners();
    });
  }

  // ---- actions (each returns an error message, or null on success) ----
  Future<String?> add(Ingredient ingredient) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      final newId = await _repo.add(id, ingredient);
      await _schedule(ingredient.copyWith(id: newId), soonIfPast: true);
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> update(Ingredient ingredient, {String? previousImagePath}) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await _repo.update(id, ingredient);
      if (previousImagePath != null && previousImagePath != ingredient.imagePath) {
        await _images.delete(previousImagePath);
      }
      await _notifications.cancel(ingredient.id);
      await _schedule(ingredient, soonIfPast: true);
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> delete(Ingredient ingredient) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await _repo.delete(id, ingredient.id);
      await _notifications.cancel(ingredient.id);
      await _images.delete(ingredient.imagePath);
      _repo.deleteNotificationLog(id, ingredient.id).ignore();
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> setStatus(Ingredient ingredient, IngredientStatus status) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await _repo.setStatus(id, ingredient.id, status);
      if (status == IngredientStatus.active) {
        await _schedule(ingredient);
      } else {
        await _notifications.cancel(ingredient.id);
      }
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> markManyUsed(List<Ingredient> items) async {
    for (final item in items) {
      final error = await setStatus(item, IngredientStatus.used);
      if (error != null) return error;
    }
    return null;
  }

  Future<void> rescheduleAll() async {
    await _notifications.cancelAll();
    if (!_notificationsOn) return;
    for (final item in active) {
      await _schedule(item);
    }
  }

  Future<void> _schedule(Ingredient item, {bool soonIfPast = false}) async {
    final id = uid;
    if (id == null || !_notificationsOn || !item.isActive || item.id.isEmpty) return;
    final when = await _notifications.scheduleExpiryReminder(
      ingredientId: item.id,
      name: item.name,
      expiryDate: item.expiryDate,
      daysBefore: _reminderDays,
      soonIfPast: soonIfPast,
    );
    if (when != null) {
      try {
        await _repo.logNotification(id, item.id, when);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
