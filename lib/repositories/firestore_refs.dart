import 'package:cloud_firestore/cloud_firestore.dart';

/// Central place for Firestore paths. All private data lives under
/// users/{uid}, which keeps the security rules simple.
class FirestoreRefs {
  FirestoreRefs._();

  static FirebaseFirestore get db => FirebaseFirestore.instance;

  static DocumentReference<Map<String, dynamic>> user(String uid) =>
      db.collection('users').doc(uid);

  static CollectionReference<Map<String, dynamic>> sub(String uid, String name) =>
      user(uid).collection(name);

  static const ingredients = 'ingredients';
  static const favorites = 'favorites';
  static const groceryItems = 'grocery_items';
  static const mealPlans = 'meal_plans';
  static const budgetRecords = 'budget_records';
  static const cookingHistory = 'cooking_history';
  static const notifications = 'notifications';
}
