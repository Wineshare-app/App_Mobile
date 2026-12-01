import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';

/// Réponse de l'établissement à un avis (spec messagerie §2.3) : un commentaire de la publication,
/// écrit par `CommentRepository.add` de commun (qui incrémente `replyCount` dans le même batch).
class ReviewReplyRepository {
  final FirebaseFirestore _db;
  ReviewReplyRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Réponse du propriétaire [ownerUid] à l'avis [postId], ou null.
  Future<CommentModel?> replyOf(String postId, {required String ownerUid}) async {
    final snap = await _db
        .collection(FsCollections.posts)
        .doc(postId)
        .collection(FsCollections.commentary)
        .where('sender.id', isEqualTo: ownerUid)
        .limit(1)
        .get();
    return snap.docs.isEmpty ? null : CommentModel.fromDoc(snap.docs.first);
  }

  /// Publie [text] sous le nom et le logo de [establishment]. Son `ownerUid` est le compte connecté.
  Future<void> reply({required String postId, required EstablishmentModel establishment, required String text}) =>
      CommentRepository(_db).add(
        postId: postId,
        draft: CommentModel(
          sender: PostAuthor(
            id: establishment.ownerUid!,
            firstname: establishment.name,
            userProfileImage: establishment.logoUrl == null ? null : SizedImage(url: establishment.logoUrl),
          ),
          commentary: text.trim(),
        ),
      );
}
