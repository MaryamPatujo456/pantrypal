import 'package:cloud_firestore/cloud_firestore.dart';

import 'firestore_refs.dart';

class FavoritesRepository {
  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirestoreRefs.sub(uid, FirestoreRefs.favorites);

  Stream<Set<String>> watchIds(String uid) =>
      _col(uid).snapshots().map((s) => s.docs.map((d) => d.id).toSet());

  Future<void> add(String uid, String recipeId) =>
      _col(uid).doc(recipeId).set({'recipeId': recipeId, 'addedAt': Timestamp.now()});

  Future<void> remove(String uid, String recipeId) => _col(uid).doc(recipeId).delete();
}
