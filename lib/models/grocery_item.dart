import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/firestore_utils.dart';

/// Stored at users/{uid}/grocery_items/{id}.
class GroceryItem {
  const GroceryItem({
    this.id = '',
    required this.name,
    required this.normalizedName,
    required this.quantity,
    required this.unit,
    required this.category,
    this.isPurchased = false,
    this.estimatedPrice = 0,
    this.sourceRecipeId,
    this.sourceRecipeName,
    required this.createdAt,
    this.purchasedAt,
  });

  final String id;
  final String name;
  final String normalizedName;
  final double quantity;
  final String unit;
  final String category;
  final bool isPurchased;
  final double estimatedPrice;
  final String? sourceRecipeId;
  final String? sourceRecipeName;
  final DateTime createdAt;
  final DateTime? purchasedAt;

  Map<String, dynamic> toMap() => {
        'name': name,
        'normalizedName': normalizedName,
        'quantity': quantity,
        'unit': unit,
        'category': category,
        'isPurchased': isPurchased,
        'estimatedPrice': estimatedPrice,
        'sourceRecipeId': sourceRecipeId,
        'sourceRecipeName': sourceRecipeName,
        'createdAt': Timestamp.fromDate(createdAt),
        'purchasedAt': timestampOrNull(purchasedAt),
      };

  factory GroceryItem.fromMap(String id, Map<String, dynamic> map) => GroceryItem(
        id: id,
        name: (map['name'] as String?) ?? '',
        normalizedName: (map['normalizedName'] as String?) ?? '',
        quantity: doubleFrom(map['quantity'], 1),
        unit: (map['unit'] as String?) ?? 'pcs',
        category: (map['category'] as String?) ?? 'Other',
        isPurchased: (map['isPurchased'] as bool?) ?? false,
        estimatedPrice: doubleFrom(map['estimatedPrice']),
        sourceRecipeId: map['sourceRecipeId'] as String?,
        sourceRecipeName: map['sourceRecipeName'] as String?,
        createdAt: dateFrom(map['createdAt']) ?? DateTime.now(),
        purchasedAt: dateFrom(map['purchasedAt']),
      );
}
