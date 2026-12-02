import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/grocery_item.dart';
import 'firestore_refs.dart';

class GroceryRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirestoreRefs.sub(uid, FirestoreRefs.groceryItems);

  Stream<List<GroceryItem>> watchAll(String uid) => _col(uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => GroceryItem.fromMap(d.id, d.data())).toList());

  Future<void> add(String uid, GroceryItem item) => _col(uid).add(item.toMap());

  Future<void> addMany(String uid, List<GroceryItem> items) async {
    final batch = FirestoreRefs.db.batch();
    for (final item in items) {
      batch.set(_col(uid).doc(), item.toMap());
    }
    await batch.commit();
  }

  Future<void> update(String uid, GroceryItem item) => _col(uid).doc(item.id).set(item.toMap());

  Future<void> setPurchased(String uid, String id, bool purchased) => _col(uid).doc(id).update({
        'isPurchased': purchased,
        'purchasedAt': purchased ? Timestamp.now() : null,
      });

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();

  Future<void> deleteMany(String uid, List<String> ids) async {
    final batch = FirestoreRefs.db.batch();
    for (final id in ids) {
      batch.delete(_col(uid).doc(id));
    }
    await batch.commit();
  }
}
