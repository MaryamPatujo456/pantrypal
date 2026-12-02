import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/cooking_history_entry.dart';
import 'firestore_refs.dart';

class HistoryRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirestoreRefs.sub(uid, FirestoreRefs.cookingHistory);

  Stream<List<CookingHistoryEntry>> watchAll(String uid) => _col(uid)
      .orderBy('cookedAt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map((d) => CookingHistoryEntry.fromMap(d.id, d.data())).toList());

  Future<void> add(String uid, CookingHistoryEntry entry) => _col(uid).add(entry.toMap());

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();
}
