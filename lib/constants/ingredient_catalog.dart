import '../logic/name_normalizer.dart';

/// Common ingredients with their categories. Powers name suggestions,
/// automatic category selection and grocery-list grouping.
class IngredientCatalog {
  IngredientCatalog._();

  static const List<MapEntry<String, String>> _entries = [
    // Vegetables
    MapEntry('Onion', 'Vegetables'), MapEntry('Tomato', 'Vegetables'),
    MapEntry('Garlic', 'Vegetables'), MapEntry('Ginger', 'Vegetables'),
    MapEntry('Potato', 'Vegetables'), MapEntry('Green chili', 'Vegetables'),
    MapEntry('Coriander', 'Vegetables'), MapEntry('Mint', 'Vegetables'),
    MapEntry('Green onion', 'Vegetables'), MapEntry('Bell pepper', 'Vegetables'),
    MapEntry('Carrot', 'Vegetables'), MapEntry('Cucumber', 'Vegetables'),
    MapEntry('Spinach', 'Vegetables'), MapEntry('Cabbage', 'Vegetables'),
    MapEntry('Peas', 'Vegetables'), MapEntry('Eggplant', 'Vegetables'),
    MapEntry('Cauliflower', 'Vegetables'), MapEntry('Lettuce', 'Vegetables'),
    MapEntry('Mushroom', 'Vegetables'), MapEntry('Zucchini', 'Vegetables'),
    // Fruits
    MapEntry('Lemon', 'Fruits'), MapEntry('Lime', 'Fruits'),
    MapEntry('Banana', 'Fruits'), MapEntry('Apple', 'Fruits'),
    MapEntry('Mango', 'Fruits'), MapEntry('Strawberry', 'Fruits'),
    // Dairy & Eggs
    MapEntry('Milk', 'Dairy & Eggs'), MapEntry('Yogurt', 'Dairy & Eggs'),
    MapEntry('Butter', 'Dairy & Eggs'), MapEntry('Cheese', 'Dairy & Eggs'),
    MapEntry('Cream', 'Dairy & Eggs'), MapEntry('Paneer', 'Dairy & Eggs'),
    MapEntry('Egg', 'Dairy & Eggs'), MapEntry('Ghee', 'Dairy & Eggs'),
    // Meat & Poultry
    MapEntry('Chicken', 'Meat & Poultry'), MapEntry('Beef', 'Meat & Poultry'),
    MapEntry('Mutton', 'Meat & Poultry'), MapEntry('Minced meat', 'Meat & Poultry'),
    // Seafood
    MapEntry('Fish', 'Seafood'), MapEntry('Prawn', 'Seafood'),
    // Grains & Bread
    MapEntry('Rice', 'Grains & Bread'), MapEntry('Bread', 'Grains & Bread'),
    MapEntry('Flour', 'Grains & Bread'), MapEntry('Wheat flour', 'Grains & Bread'),
    MapEntry('Pasta', 'Grains & Bread'), MapEntry('Noodles', 'Grains & Bread'),
    MapEntry('Oats', 'Grains & Bread'), MapEntry('Semolina', 'Grains & Bread'),
    MapEntry('Cornflour', 'Grains & Bread'),
    // Pulses
    MapEntry('Lentils', 'Pulses & Legumes'), MapEntry('Chickpeas', 'Pulses & Legumes'),
    MapEntry('Red kidney beans', 'Pulses & Legumes'),
    // Spices & Herbs
    MapEntry('Salt', 'Spices & Herbs'), MapEntry('Black pepper', 'Spices & Herbs'),
    MapEntry('Chili powder', 'Spices & Herbs'), MapEntry('Turmeric', 'Spices & Herbs'),
    MapEntry('Cumin', 'Spices & Herbs'), MapEntry('Garam masala', 'Spices & Herbs'),
    MapEntry('Coriander powder', 'Spices & Herbs'), MapEntry('Cinnamon', 'Spices & Herbs'),
    MapEntry('Cardamom', 'Spices & Herbs'), MapEntry('Chili flakes', 'Spices & Herbs'),
    MapEntry('Oregano', 'Spices & Herbs'), MapEntry('Paprika', 'Spices & Herbs'),
    MapEntry('Biryani masala', 'Spices & Herbs'), MapEntry('Chaat masala', 'Spices & Herbs'),
    MapEntry('Bay leaf', 'Spices & Herbs'),
    // Condiments & Oils
    MapEntry('Oil', 'Condiments & Oils'), MapEntry('Olive oil', 'Condiments & Oils'),
    MapEntry('Soy sauce', 'Condiments & Oils'), MapEntry('Vinegar', 'Condiments & Oils'),
    MapEntry('Ketchup', 'Condiments & Oils'), MapEntry('Mayonnaise', 'Condiments & Oils'),
    MapEntry('Honey', 'Condiments & Oils'), MapEntry('Tomato paste', 'Condiments & Oils'),
    MapEntry('Chili sauce', 'Condiments & Oils'),
    // Baking
    MapEntry('Sugar', 'Baking'), MapEntry('Brown sugar', 'Baking'),
    MapEntry('Baking powder', 'Baking'), MapEntry('Baking soda', 'Baking'),
    MapEntry('Vanilla essence', 'Baking'), MapEntry('Cocoa powder', 'Baking'),
    // Beverages
    MapEntry('Tea', 'Beverages'), MapEntry('Coffee', 'Beverages'),
    // Other
    MapEntry('Water', 'Other'),
  ];

  /// Display names for autocomplete suggestions.
  static List<String> get suggestions => _entries.map((e) => e.key).toList();

  static final Map<String, String> _categoryByNormalized = {
    for (final e in _entries) NameNormalizer.normalize(e.key): e.value,
  };

  /// Category for a normalized ingredient name, or 'Other' if unknown.
  /// Also understands more specific names, e.g. "basmati rice" -> Grains.
  static String categoryFor(String normalizedName) {
    final direct = _categoryByNormalized[normalizedName];
    if (direct != null) return direct;
    for (final entry in _categoryByNormalized.entries) {
      if (NameNormalizer.matches(normalizedName, entry.key)) return entry.value;
    }
    return 'Other';
  }
}
