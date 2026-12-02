/// An ingredient category with an emoji and a typical shelf life,
/// used to suggest an expiry date when the user adds an item.
class IngredientCategory {
  const IngredientCategory(this.name, this.emoji, this.shelfLifeDays);

  final String name;
  final String emoji;
  final int shelfLifeDays;
}

/// App-wide fixed lists (categories, units, locations...).
class AppConstants {
  AppConstants._();

  static const String currency = 'Rs';

  static const List<IngredientCategory> categories = [
    IngredientCategory('Vegetables', '🥕', 7),
    IngredientCategory('Fruits', '🍎', 7),
    IngredientCategory('Dairy & Eggs', '🧀', 10),
    IngredientCategory('Meat & Poultry', '🍗', 3),
    IngredientCategory('Seafood', '🐟', 2),
    IngredientCategory('Grains & Bread', '🍞', 90),
    IngredientCategory('Pulses & Legumes', '🫘', 180),
    IngredientCategory('Spices & Herbs', '🌿', 365),
    IngredientCategory('Condiments & Oils', '🫙', 180),
    IngredientCategory('Baking', '🧁', 180),
    IngredientCategory('Snacks', '🍪', 60),
    IngredientCategory('Beverages', '🧃', 120),
    IngredientCategory('Frozen', '🧊', 90),
    IngredientCategory('Other', '🧺', 30),
  ];

  static IngredientCategory categoryByName(String name) => categories.firstWhere(
        (c) => c.name == name,
        orElse: () => categories.last,
      );

  static const List<String> units = [
    'g', 'kg', 'ml', 'L', 'pcs', 'dozen', 'tsp', 'tbsp', 'cup', 'pack',
  ];

  static const List<String> storageLocations = ['Fridge', 'Freezer', 'Pantry'];

  static const List<String> recipeCategories = [
    'Breakfast', 'Lunch', 'Dinner', 'Snack', 'Dessert', 'Drink',
  ];

  static const List<String> difficulties = ['Easy', 'Medium', 'Hard'];

  static const List<String> dietaryOptions = ['Vegetarian', 'Egg-free', 'Dairy-free'];

  static const List<String> mealSlots = ['breakfast', 'lunch', 'dinner'];

  static const Map<String, String> mealSlotLabels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
  };

  /// Which recipe categories suit each meal slot (first = best fit).
  static const Map<String, List<String>> slotCategories = {
    'breakfast': ['Breakfast', 'Drink', 'Snack'],
    'lunch': ['Lunch', 'Snack', 'Dinner'],
    'dinner': ['Dinner', 'Lunch'],
  };

  static const List<String> weekDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Ingredients users commonly always have; selectable in Settings.
  static const List<String> stapleOptions = [
    'Salt', 'Water', 'Oil', 'Black pepper', 'Sugar', 'Chili powder', 'Turmeric',
  ];
  static const List<String> defaultStaples = ['Salt', 'Water', 'Oil', 'Black pepper'];
}
