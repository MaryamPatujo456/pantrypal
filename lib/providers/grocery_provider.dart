import 'dart:async';

import '../constants/app_constants.dart';
import '../constants/ingredient_catalog.dart';
import '../logic/name_normalizer.dart';
import '../models/grocery_item.dart';
import '../models/ingredient.dart';
import '../models/recipe.dart';
import '../repositories/grocery_repository.dart';
import '../utils/app_date_utils.dart';
import '../utils/error_messages.dart';
import 'inventory_provider.dart';
import 'user_scoped_provider.dart';

class GroceryProvider extends UserScopedProvider {
  GroceryProvider(this._repo);

  final GroceryRepository _repo;
  StreamSubscription<List<GroceryItem>>? _sub;
  List<GroceryItem> _items = [];
  bool _loading = false;
  String? _error;

  bool get isLoading => _loading;
  String? get error => _error;
  List<GroceryItem> get items => _items;
  List<GroceryItem> get pending => _items.where((i) => !i.isPurchased).toList();
  List<GroceryItem> get purchased => _items.where((i) => i.isPurchased).toList();
  double get pendingCost => pending.fold(0.0, (s, i) => s + i.estimatedPrice);

  /// Groups items by category, in the same order as the category list.
  Map<String, List<GroceryItem>> grouped(List<GroceryItem> list) {
    final map = <String, List<GroceryItem>>{};
    for (final c in AppConstants.categories) {
      final inCat = list.where((i) => i.category == c.name).toList();
      if (inCat.isNotEmpty) map[c.name] = inCat;
    }
    final known = AppConstants.categories.map((c) => c.name).toSet();
    final others = list.where((i) => !known.contains(i.category)).toList();
    if (others.isNotEmpty) map.putIfAbsent('Other', () => []).addAll(others);
    return map;
  }

  @override
  void onUserChanged(String? uid) {
    _sub?.cancel();
    _items = [];
    _error = null;
    if (uid == null) {
      _loading = false;
      return;
    }
    _loading = true;
    _sub = _repo.watchAll(uid).listen((items) {
      _items = items;
      _loading = false;
      _error = null;
      notifyListeners();
    }, onError: (Object e) {
      _loading = false;
      _error = ErrorMessages.from(e);
      notifyListeners();
    });
  }

  Future<String?> _guard(Future<void> Function(String uid) action) async {
    final id = uid;
    if (id == null) return 'Please sign in again.';
    try {
      await action(id);
      return null;
    } catch (e) {
      return ErrorMessages.from(e);
    }
  }

  Future<String?> add({
    required String name,
    required double quantity,
    required String unit,
    required String category,
    double price = 0,
  }) =>
      _guard((id) => _repo.add(
            id,
            GroceryItem(
              name: name.trim(),
              normalizedName: NameNormalizer.normalize(name),
              quantity: quantity,
              unit: unit,
              category: category,
              estimatedPrice: price,
              createdAt: DateTime.now(),
            ),
          ));

  Future<String?> update(GroceryItem item) => _guard((id) => _repo.update(id, item));

  Future<String?> togglePurchased(GroceryItem item) =>
      _guard((id) => _repo.setPurchased(id, item.id, !item.isPurchased));

  Future<String?> delete(GroceryItem item) => _guard((id) => _repo.delete(id, item.id));

  Future<String?> clearPurchased() =>
      _guard((id) => _repo.deleteMany(id, purchased.map((i) => i.id).toList()));

  /// Adds recipe ingredients that are not already on the pending list.
  /// Returns how many were added (or -1 on error).
  Future<int> addRecipeIngredients(
    List<RecipeIngredient> ingredients, {
    String? recipeId,
    String? recipeName,
  }) async {
    final id = uid;
    if (id == null) return -1;
    final onList = pending.map((i) => i.normalizedName).toSet();
    final toAdd = <GroceryItem>[];
    for (final ri in ingredients) {
      if (onList.contains(ri.normalizedName)) continue;
      onList.add(ri.normalizedName);
      toAdd.add(GroceryItem(
        name: ri.name,
        normalizedName: ri.normalizedName,
        quantity: ri.quantity,
        unit: ri.unit,
        category: IngredientCatalog.categoryFor(ri.normalizedName),
        estimatedPrice: ri.estimatedPrice,
        sourceRecipeId: recipeId,
        sourceRecipeName: recipeName,
        createdAt: DateTime.now(),
      ));
    }
    if (toAdd.isEmpty) return 0;
    try {
      await _repo.addMany(id, toAdd);
      return toAdd.length;
    } catch (_) {
      return -1;
    }
  }

  /// Moves purchased items into the pantry with a suggested expiry date
  /// (based on category), then removes them from the list.
  Future<int> movePurchasedToPantry(InventoryProvider inventory) async {
    final id = uid;
    if (id == null) return -1;
    final items = purchased;
    var moved = 0;
    for (final g in items) {
      final cat = AppConstants.categoryByName(g.category);
      final now = DateTime.now();
      final error = await inventory.add(Ingredient(
        name: g.name,
        normalizedName: g.normalizedName,
        category: cat.name,
        quantity: g.quantity,
        unit: g.unit,
        storageLocation: _defaultLocation(cat.name),
        purchaseDate: AppDateUtils.today(),
        expiryDate: AppDateUtils.addDays(AppDateUtils.today(), cat.shelfLifeDays),
        estimatedPrice: g.estimatedPrice,
        createdAt: now,
        updatedAt: now,
      ));
      if (error == null) {
        await _repo.delete(id, g.id);
        moved++;
      }
    }
    return moved;
  }

  static String _defaultLocation(String category) {
    const fridge = {'Vegetables', 'Fruits', 'Dairy & Eggs', 'Meat & Poultry', 'Seafood'};
    if (category == 'Frozen') return 'Freezer';
    if (fridge.contains(category)) return 'Fridge';
    return 'Pantry';
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
