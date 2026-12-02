import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';
import 'firestore_refs.dart';

class UserRepository {
  Stream<UserProfile?> watchProfile(String uid) => FirestoreRefs.user(uid).snapshots().map(
        (doc) => doc.exists && doc.data() != null ? UserProfile.fromMap(uid, doc.data()!) : null,
      );

  Future<void> saveProfile(UserProfile profile) =>
      FirestoreRefs.user(profile.uid).set(profile.toMap(), SetOptions(merge: true));
}
