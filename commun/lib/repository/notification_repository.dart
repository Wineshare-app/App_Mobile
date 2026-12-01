import 'package:cloud_firestore/cloud_firestore.dart';
import '../consts/firestore_collections.dart';
import '../models/app_notification.dart';

/// Les 50 dernières notifications ; la pastille compte les non lues parmi elles.
const int kNotificationsLimit = 50;

/// `users/{uid}/notifications/{id}` : écrit par le serveur seul, le titulaire lit, marque lu et supprime.
class NotificationRepository {
  final FirebaseFirestore _db;
  NotificationRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String uid) => _db.collection(FsCollections.users).doc(uid).collection(FsCollections.notifications);

  /// Les plus récentes d'abord, en temps réel.
  Stream<List<AppNotification>> watch(String uid) =>
      _col(uid).orderBy('sendAt', descending: true).limit(kNotificationsLimit).snapshots().map((s) => s.docs.map(AppNotification.fromDoc).toList());

  /// Par lot. Seul champ que les règles laissent écrire au titulaire, et seulement vers `true`.
  Future<void> markRead(String uid, Iterable<String> ids) async {
    if (ids.isEmpty) return;
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_col(uid).doc(id), {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();
}
