import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';

/// Lecture d'une publication par son id (page `post/:id`). Absent de `PostRepository` (commun est figé).
class PostReader {
  final FirebaseFirestore _db;
  PostReader([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Temps réel (compteurs) ; `null` si la publication n'existe plus ou est illisible.
  Stream<PostModel?> watch(String id) => _db.collection(FsCollections.posts).doc(id).snapshots().map((d) {
        if (!d.exists) return null;
        try {
          return PostModel.fromDoc(d);
        } catch (e) {
          debugPrint('post $id illisible: $e');
          return null;
        }
      });
}

final postReaderProvider = Provider((_) => PostReader());

final postProvider = StreamProvider.autoDispose.family<PostModel?, String>((ref, id) => ref.watch(postReaderProvider).watch(id));
