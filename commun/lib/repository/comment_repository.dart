import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/comment_model.dart';

/// posts/{id}/commentary — layout kosmos_commentary (spec §2, §3.3).
class CommentRepository {
  final FirebaseFirestore _db;
  CommentRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _comments(String postId) =>
      _db.collection(FsCollections.posts).doc(postId).collection(FsCollections.commentary);

  /// Un doc malformé est ignoré plutôt que de faire échouer tout le stream.
  CommentModel? _parse(DocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      return CommentModel.fromDoc(doc);
    } catch (e) {
      debugPrint('comment ${doc.id} ignoré: $e');
      return null;
    }
  }

  /// Ordre chronologique (le package trie desc — écart assumé, spec §7).
  Stream<List<CommentModel>> watch(String postId) =>
      _comments(postId).orderBy('sendAt').snapshots().map((s) => s.docs.map(_parse).whereType<CommentModel>().toList());

  /// Ajout + `replyCount` du post dans le même batch. `sendAt` = horodatage serveur.
  Future<void> add({required String postId, required CommentModel draft}) async {
    final data = draft.toJson()..remove('id');
    final batch = _db.batch()
      ..set(_comments(postId).doc(), {
        ...data,
        'senderRef': _db.collection(FsCollections.users).doc(draft.sender.id),
        'sendAt': FieldValue.serverTimestamp(),
      })
      ..update(_db.collection(FsCollections.posts).doc(postId), {'replyCount': FieldValue.increment(1)});
    await batch.commit();
  }

  /// Modifie son commentaire : `commentary`, `note` (seulement si fournie) et `editedAt` (horodatage serveur) — seuls
  /// champs que les règles laissent changer. `replyTo` et les autres champs ne sont pas touchés.
  Future<void> update({required String postId, required String commentId, required String text, double? note}) =>
      _comments(postId).doc(commentId).update({
        'commentary': text,
        if (note != null) 'note': note,
        'editedAt': FieldValue.serverTimestamp(),
      });

  /// Supprime le document seul. `replyCount` est décrémenté par le serveur (déclencheur) : les règles n'autorisent
  /// un client qu'à l'incrémenter, jamais à le décrémenter.
  Future<void> delete({required String postId, required String commentId}) => _comments(postId).doc(commentId).delete();
}
