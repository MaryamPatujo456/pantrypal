import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/firestore_utils.dart';

/// Stored at users/{uid}.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.dietaryPreferences = const [],
    this.preferredCategories = const [],
    this.weeklyBudget = 10000,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final List<String> dietaryPreferences;
  final List<String> preferredCategories;
  final double weeklyBudget;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'dietaryPreferences': dietaryPreferences,
        'preferredCategories': preferredCategories,
        'weeklyBudget': weeklyBudget,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) => UserProfile(
        uid: uid,
        name: (map['name'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        dietaryPreferences: stringListFrom(map['dietaryPreferences']),
        preferredCategories: stringListFrom(map['preferredCategories']),
        weeklyBudget: doubleFrom(map['weeklyBudget'], 10000),
        createdAt: dateFrom(map['createdAt']) ?? DateTime.now(),
      );

  UserProfile copyWith({
    String? name,
    List<String>? dietaryPreferences,
    List<String>? preferredCategories,
    double? weeklyBudget,
  }) =>
      UserProfile(
        uid: uid,
        name: name ?? this.name,
        email: email,
        dietaryPreferences: dietaryPreferences ?? this.dietaryPreferences,
        preferredCategories: preferredCategories ?? this.preferredCategories,
        weeklyBudget: weeklyBudget ?? this.weeklyBudget,
        createdAt: createdAt,
      );
}
