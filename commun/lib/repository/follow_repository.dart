import 'package:cloud_firestore/cloud_firestore.dart';
import '../consts/firestore_collections.dart';

/// Follow unilatéral (spec §2) : users/{me}/following/{uid} + miroir users/{uid}/followers/{me}
/// + compteurs dénormalisés `userData.followerCount` / `userData.followingCount`.
/// Lecture puis batch, sans transaction, comme like/unlike.
class FollowRepository {
  final FirebaseFirestore _db;
  FollowRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) => _db.collection(FsCollections.users).doc(uid);
  DocumentReference<Map<String, dynamic>> _following(String me, String uid) => _user(me).collection(FsCollections.following).doc(uid);
  DocumentReference<Map<String, dynamic>> _followers(String uid, String me) => _user(uid).collection(FsCollections.followers).doc(me);

  Stream<bool> watchIsFollowing(String me, String uid) => _following(me, uid).snapshots().map((d) => d.exists);

  Future<void> follow(String me, String uid) async {
    if (me == uid) return;
    if ((await _following(me, uid).get()).exists) return;
    final stamp = {'createdAt': FieldValue.serverTimestamp()};
    // set(merge:true) avec une map imbriquée (pas un chemin pointé) : crée `users/{uid}` s'il est
    // absent au lieu de faire échouer tout le batch (C1, même motif que post_repository.create).
    await (_db.batch()
          ..set(_following(me, uid), stamp)
          ..set(_followers(uid, me), stamp)
          ..set(_user(uid), {'userData': {'followerCount': FieldValue.increment(1)}}, SetOptions(merge: true))
          ..set(_user(me), {'userData': {'followingCount': FieldValue.increment(1)}}, SetOptions(merge: true)))
        .commit();
  }

  Future<void> unfollow(String me, String uid) async {
    if (me == uid) return;
    if (!(await _following(me, uid).get()).exists) return;
    await (_db.batch()
          ..delete(_following(me, uid))
          ..delete(_followers(uid, me))
          ..set(_user(uid), {'userData': {'followerCount': FieldValue.increment(-1)}}, SetOptions(merge: true))
          ..set(_user(me), {'userData': {'followingCount': FieldValue.increment(-1)}}, SetOptions(merge: true)))
        .commit();
  }
}
