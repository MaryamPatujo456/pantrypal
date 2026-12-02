/// Makes ingredient names comparable: "Roma Tomatoes" and "tomato" both
/// become "tomato". Used by recipe matching and the grocery list.
class NameNormalizer {
  NameNormalizer._();

  static const Map<String, String> _aliases = {
    'roma tomato': 'tomato', 'cherry tomato': 'tomato',
    'red onion': 'onion', 'white onion': 'onion', 'pyaz': 'onion',
    'garlic clove': 'garlic', 'lehsan': 'garlic',
    'adrak': 'ginger', 'aloo': 'potato',
    'spring onion': 'green onion', 'scallion': 'green onion',
    'capsicum': 'bell pepper', 'shimla mirch': 'bell pepper',
    'cilantro': 'coriander', 'coriander leaf': 'coriander', 'dhania': 'coriander',
    'fresh coriander': 'coriander', 'pudina': 'mint', 'mint leaf': 'mint',
    'aubergine': 'eggplant', 'brinjal': 'eggplant', 'baingan': 'eggplant',
    'courgette': 'zucchini', 'palak': 'spinach', 'gobi': 'cauliflower',
    'matar': 'pea', 'green pea': 'pea', 'mushroom': 'mushroom',
    'chilli': 'chili', 'chilly': 'chili', 'chily': 'chili',
    'green chilli': 'green chili', 'green chilly': 'green chili', 'green chily': 'green chili',
    'hari mirch': 'green chili',
    'red chilli powder': 'chili powder', 'red chili powder': 'chili powder',
    'chilli powder': 'chili powder', 'lal mirch': 'chili powder',
    'chilli flake': 'chili flakes', 'chili flake': 'chili flakes', 'red chili flake': 'chili flakes',
    'haldi': 'turmeric', 'zeera': 'cumin', 'jeera': 'cumin', 'cumin seed': 'cumin',
    'elaichi': 'cardamom', 'bay leave': 'bay leaf', 'tez patta': 'bay leaf',
    'curd': 'yogurt', 'yoghurt': 'yogurt', 'dahi': 'yogurt', 'plain yogurt': 'yogurt',
    'doodh': 'milk', 'full cream milk': 'milk', 'whole milk': 'milk',
    'anda': 'egg', 'cheddar': 'cheese', 'cheddar cheese': 'cheese', 'mozzarella': 'cheese',
    'mozzarella cheese': 'cheese', 'fresh cream': 'cream', 'cooking cream': 'cream',
    'desi ghee': 'ghee',
    'chicken breast': 'chicken', 'chicken thigh': 'chicken', 'murgh': 'chicken',
    'keema': 'minced meat', 'mince': 'minced meat', 'beef mince': 'minced meat',
    'ground beef': 'minced meat', 'gosht': 'mutton', 'lamb': 'mutton',
    'shrimp': 'prawn', 'jhinga': 'prawn',
    'chawal': 'rice', 'basmati': 'rice',
    'maida': 'flour', 'all purpose flour': 'flour', 'plain flour': 'flour',
    'atta': 'wheat flour', 'whole wheat flour': 'wheat flour',
    'spaghetti': 'pasta', 'macaroni': 'pasta', 'penne': 'pasta',
    'noodle': 'noodles', 'oat': 'oats', 'rolled oat': 'oats', 'suji': 'semolina',
    'corn flour': 'cornflour', 'cornstarch': 'cornflour', 'corn starch': 'cornflour',
    'pita': 'bread', 'pita bread': 'bread', 'naan': 'bread', 'bun': 'bread',
    'tortilla': 'bread', 'bread slice': 'bread',
    'dal': 'lentil', 'daal': 'lentil', 'masoor': 'lentil', 'masoor dal': 'lentil',
    'red lentil': 'lentil', 'chana dal': 'lentil', 'moong dal': 'lentil',
    'chana': 'chickpea', 'kabuli chana': 'chickpea', 'garbanzo': 'chickpea',
    'garbanzo bean': 'chickpea', 'rajma': 'red kidney bean', 'kidney bean': 'red kidney bean',
    'cooking oil': 'oil', 'vegetable oil': 'oil', 'sunflower oil': 'oil', 'canola oil': 'oil',
    'namak': 'salt', 'pepper': 'black pepper', 'kali mirch': 'black pepper',
    'cheeni': 'sugar', 'white sugar': 'sugar', 'shahad': 'honey',
    'lemon juice': 'lemon', 'lime juice': 'lime', 'nimbu': 'lemon',
    'tomato puree': 'tomato paste', 'tomato ketchup': 'ketchup', 'mayo': 'mayonnaise',
    'vanilla extract': 'vanilla essence', 'vanilla': 'vanilla essence', 'cocoa': 'cocoa powder',
    'tea leave': 'tea', 'tea leaf': 'tea', 'chai patti': 'tea', 'black tea': 'tea',
    'pani': 'water', 'kela': 'banana', 'seb': 'apple', 'aam': 'mango',
  };

  /// Lowercases, removes punctuation, singularises the last word and
  /// applies common aliases (including Urdu names).
  static String normalize(String input) {
    var s = input.toLowerCase().trim();
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return s;
    final direct = _aliases[s];
    if (direct != null) return direct;

    final words = s.split(' ');
    words[words.length - 1] = _singular(words.last);
    s = words.join(' ');
    return _aliases[s] ?? s;
  }

  static String _singular(String w) {
    if (w.length <= 3) return w;
    if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
    if (w.endsWith('oes')) return w.substring(0, w.length - 2);
    if (w.endsWith('ches') || w.endsWith('shes') || w.endsWith('xes') || w.endsWith('sses')) {
      return w.substring(0, w.length - 2);
    }
    if (w.endsWith('s') && !w.endsWith('ss') && !w.endsWith('us') && !w.endsWith('is')) {
      return w.substring(0, w.length - 1);
    }
    return w;
  }

  /// True if a pantry item satisfies a recipe ingredient.
  /// A more specific pantry name also counts: "basmati rice" covers "rice".
  static bool matches(String pantryName, String recipeName) {
    if (pantryName.isEmpty || recipeName.isEmpty) return false;
    return pantryName == recipeName || pantryName.endsWith(' $recipeName');
  }

  /// "green chili" -> "Green chili"
  static String display(String normalized) {
    if (normalized.isEmpty) return normalized;
    return normalized[0].toUpperCase() + normalized.substring(1);
  }
}
