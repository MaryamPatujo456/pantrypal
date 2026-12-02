import 'dart:async';

import '../repositories/favorites_repository.dart';
import '../utils/error_messages.dart';
import 'user_scoped_provider.dart';

class FavoritesProvider extends UserScopedProvider {
  FavoritesProvider(this._repo);

  final FavoritesRepository _repo;
  StreamSubscription<Set<String>>? _sub;
  Set<String> _ids = {};

  Set<String> get ids => _ids;
  bool isFavorite(String recipeId) => _ids.contains(recipeId);

  @override
  void onUserChanged(String? uid) {
    _sub?.cancel();
    _ids = {};
    if (uid == null) return;
    _sub = _repo.watchIds(uid).listen((ids) {
      _ids = ids;
      notifyListeners();
    }, onError: (_) {});
  }

  /// Returns an error message, or null on success.
  Future<String?> toggle(String recipeId) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      if (isFavorite(recipeId)) {
        await _repo.remove(id, recipeId);
      } else {
        await _repo.add(id, recipeId);
      }
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
