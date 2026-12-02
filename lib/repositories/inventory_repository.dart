import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ingredient.dart';
import 'firestore_refs.dart';

class InventoryRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirestoreRefs.sub(uid, FirestoreRefs.ingredients);

  /// All items (active, used, discarded), newest first.
  /// A single orderBy needs no composite index.
  Stream<List<Ingredient>> watchAll(String uid) => _col(uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Ingredient.fromMap(d.id, d.data())).toList());

  Future<String> add(String uid, Ingredient ingredient) async {
    final ref = await _col(uid).add(ingredient.toMap());
    return ref.id;
  }

  Future<void> update(String uid, Ingredient ingredient) =>
      _col(uid).doc(ingredient.id).set(ingredient.toMap());

  Future<void> setStatus(String uid, String id, IngredientStatus status) =>
      _col(uid).doc(id).update({
        'status': status.name,
        'usedAt': status == IngredientStatus.active ? null : Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();

  /// Keeps a record of scheduled reminders (users/{uid}/notifications).
  Future<void> logNotification(String uid, String ingredientId, DateTime when) =>
      FirestoreRefs.sub(uid, FirestoreRefs.notifications).doc(ingredientId).set({
        'ingredientId': ingredientId,
        'type': 'expiry_reminder',
        'scheduledFor': Timestamp.fromDate(when),
        'createdAt': Timestamp.now(),
      });

  Future<void> deleteNotificationLog(String uid, String ingredientId) =>
      FirestoreRefs.sub(uid, FirestoreRefs.notifications).doc(ingredientId).delete();
}
