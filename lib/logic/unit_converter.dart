enum UnitFamily { weight, volume, count, other }

/// Converts quantities within the same family (g <-> kg, ml <-> cup...).
class UnitConverter {
  UnitConverter._();

  static const Map<String, double> _toBase = {
    'g': 1, 'kg': 1000,
    'ml': 1, 'L': 1000, 'tsp': 5, 'tbsp': 15, 'cup': 240,
    'pcs': 1, 'dozen': 12,
  };

  static UnitFamily familyOf(String unit) {
    switch (unit) {
      case 'g':
      case 'kg':
        return UnitFamily.weight;
      case 'ml':
      case 'L':
      case 'tsp':
      case 'tbsp':
      case 'cup':
        return UnitFamily.volume;
      case 'pcs':
      case 'dozen':
        return UnitFamily.count;
      default:
        return UnitFamily.other;
    }
  }

  /// Returns null when the units cannot be compared (e.g. g vs pcs).
  static double? convert(double quantity, String from, String to) {
    if (from == to) return quantity;
    final family = familyOf(from);
    if (family == UnitFamily.other || family != familyOf(to)) return null;
    return quantity * _toBase[from]! / _toBase[to]!;
  }

  /// 2.0 -> "2", 1.5 -> "1.5", 0.25 -> "0.25"
  static String format(double q) {
    if (q == q.roundToDouble()) return q.toInt().toString();
    var text = q.toStringAsFixed(2);
    text = text.replaceAll(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
    return text;
  }
}
