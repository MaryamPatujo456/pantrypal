import 'package:cloud_firestore/cloud_firestore.dart';

import '../logic/expiry_helper.dart';
import '../utils/app_date_utils.dart';
import '../utils/firestore_utils.dart';

enum IngredientStatus { active, used, discarded }

/// A pantry item. Stored at users/{uid}/ingredients/{id}.
/// Used and discarded items are kept (not deleted) so the waste
/// dashboard can count them.
class Ingredient {
  const Ingredient({
    this.id = '',
    required this.name,
    required this.normalizedName,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.storageLocation,
    this.purchaseDate,
    required this.expiryDate,
    this.estimatedPrice = 0,
    this.imagePath,
    this.notes,
    this.status = IngredientStatus.active,
    this.usedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String normalizedName;
  final String category;
  final double quantity;
  final String unit;
  final String storageLocation;
  final DateTime? purchaseDate;
  final DateTime expiryDate;
  final double estimatedPrice;
  final String? imagePath;
  final String? notes;
  final IngredientStatus status;
  final DateTime? usedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isActive => status == IngredientStatus.active;
  int get daysUntilExpiry => AppDateUtils.daysBetween(DateTime.now(), expiryDate);
  bool get isExpired => daysUntilExpiry < 0;

  ExpiryStatus expiryStatus(int warningDays) => ExpiryHelper.statusFor(expiryDate, warningDays);

  Map<String, dynamic> toMap() => {
        'name': name,
        'normalizedName': normalizedName,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'storageLocation': storageLocation,
        'purchaseDate': timestampOrNull(purchaseDate),
        'expiryDate': Timestamp.fromDate(expiryDate),
        'estimatedPrice': estimatedPrice,
        'imagePath': imagePath,
        'notes': notes,
        'status': status.name,
        'usedAt': timestampOrNull(usedAt),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory Ingredient.fromMap(String id, Map<String, dynamic> map) => Ingredient(
        id: id,
        name: (map['name'] as String?) ?? '',
        normalizedName: (map['normalizedName'] as String?) ?? '',
        category: (map['category'] as String?) ?? 'Other',
        quantity: doubleFrom(map['quantity'], 1),
        unit: (map['unit'] as String?) ?? 'pcs',
        storageLocation: (map['storageLocation'] as String?) ?? 'Pantry',
        purchaseDate: dateFrom(map['purchaseDate']),
        expiryDate: dateFrom(map['expiryDate']) ?? DateTime.now(),
        estimatedPrice: doubleFrom(map['estimatedPrice']),
        imagePath: map['imagePath'] as String?,
        notes: map['notes'] as String?,
        status: IngredientStatus.values.firstWhere(
          (s) => s.name == map['status'],
          orElse: () => IngredientStatus.active,
        ),
        usedAt: dateFrom(map['usedAt']),
        createdAt: dateFrom(map['createdAt']) ?? DateTime.now(),
        updatedAt: dateFrom(map['updatedAt']) ?? DateTime.now(),
      );

  Ingredient copyWith({
    String? id,
    IngredientStatus? status,
    DateTime? usedAt,
    DateTime? updatedAt,
  }) =>
      Ingredient(
        id: id ?? this.id,
        name: name,
        normalizedName: normalizedName,
        category: category,
        quantity: quantity,
        unit: unit,
        storageLocation: storageLocation,
        purchaseDate: purchaseDate,
        expiryDate: expiryDate,
        estimatedPrice: estimatedPrice,
        imagePath: imagePath,
        notes: notes,
        status: status ?? this.status,
        usedAt: usedAt ?? this.usedAt,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
