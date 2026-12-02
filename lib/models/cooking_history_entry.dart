import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/firestore_utils.dart';

/// Stored at users/{uid}/cooking_history/{id}.
class CookingHistoryEntry {
  const CookingHistoryEntry({
    this.id = '',
    required this.recipeId,
    required this.recipeName,
    required this.emoji,
    required this.cookedAt,
    this.ingredientsUsed = const [],
  });

  final String id;
  final String recipeId;
  final String recipeName;
  final String emoji;
  final DateTime cookedAt;
  final List<String> ingredientsUsed;

  Map<String, dynamic> toMap() => {
        'recipeId': recipeId,
        'recipeName': recipeName,
        'emoji': emoji,
        'cookedAt': Timestamp.fromDate(cookedAt),
        'ingredientsUsed': ingredientsUsed,
      };

  factory CookingHistoryEntry.fromMap(String id, Map<String, dynamic> map) => CookingHistoryEntry(
        id: id,
        recipeId: (map['recipeId'] as String?) ?? '',
        recipeName: (map['recipeName'] as String?) ?? '',
        emoji: (map['emoji'] as String?) ?? '🍽️',
        cookedAt: dateFrom(map['cookedAt']) ?? DateTime.now(),
        ingredientsUsed: stringListFrom(map['ingredientsUsed']),
      );
}
