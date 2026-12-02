import 'package:flutter/foundation.dart';

/// Base for providers whose data belongs to the signed-in user.
/// When the user changes (login/logout), subclasses resubscribe.
abstract class UserScopedProvider extends ChangeNotifier {
  String? _uid;
  bool _disposed = false;

  String? get uid => _uid;

  void setUser(String? newUid) {
    if (newUid == _uid) return;
    _uid = newUid;
    onUserChanged(newUid);
    // Called while widgets are building, so notify on the next microtask.
    notifyLater();
  }

  @protected
  void onUserChanged(String? uid);

  @protected
  void notifyLater() => Future.microtask(() {
        if (!_disposed) notifyListeners();
      });

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
