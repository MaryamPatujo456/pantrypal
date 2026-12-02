import 'dart:async';

import '../models/cooking_history_entry.dart';
import '../models/recipe.dart';
import '../repositories/history_repository.dart';
import '../utils/error_messages.dart';
import 'user_scoped_provider.dart';

class HistoryProvider extends UserScopedProvider {
  HistoryProvider(this._repo);

  final HistoryRepository _repo;
  StreamSubscription<List<CookingHistoryEntry>>? _sub;
  List<CookingHistoryEntry> _entries = [];
  bool _loading = false;

  List<CookingHistoryEntry> get entries => _entries;
  bool get isLoading => _loading;

  @override
  void onUserChanged(String? uid) {
    _sub?.cancel();
    _entries = [];
    if (uid == null) return;
    _loading = true;
    _sub = _repo.watchAll(uid).listen((e) {
      _entries = e;
      _loading = false;
      notifyListeners();
    }, onError: (_) {
      _loading = false;
      notifyListeners();
    });
  }

  Future<String?> logCooked(Recipe recipe, List<String> ingredientsUsed) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await _repo.add(
        id,
        CookingHistoryEntry(
          recipeId: recipe.id,
          recipeName: recipe.name,
          emoji: recipe.emoji,
          cookedAt: DateTime.now(),
          ingredientsUsed: ingredientsUsed,
        ),
      );
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> delete(String entryId) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await _repo.delete(id, entryId);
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
