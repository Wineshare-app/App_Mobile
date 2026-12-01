import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { notifiedUsers, replyToOf } from "../../comments/comments";
import { removeEntry, senderOf, uncount } from "../../comments/store";

/**
 * posts/{postId}/commentary/{commentaryId} supprimé → `replyCount` du post -1 (jamais sous 0, une fois par commentaire :
 * voir `uncount`) et retrait de l'entrée `comment-{commentaryId}` des boîtes de l'auteur du post et de l'auteur du
 * commentaire parent (`metadata.replyTo.commentId`, lu dans `commentary/{commentId}.sender.id`), pour qu'une
 * notification ne mène pas à un commentaire disparu. Les statistiques (cumulatives) ne bougent pas. Le parent a pu
 * disparaître, le post aussi : jamais une erreur. Les réponses restent. Les commentaires du seed sont ignorés.
 * Rejouable sans effet de bord (retry activé à l'export).
 */
export default async (snap: firestore.DocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  if (data == null || data.seed === true) return;
  const { postId, commentaryId } = context.params;
  const parentId = replyToOf(data);
  try {
    const [postAuthorId, parentAuthorId] = await Promise.all([uncount(postId, commentaryId), parentId === undefined ? undefined : senderOf(postId, parentId)]);
    for (const uid of notifiedUsers({ postAuthorId, parentAuthorId })) await removeEntry(uid, commentaryId, postId, data.sender?.id);
  } catch (e) {
    logger.error("[Error] onDeleteCommentary: ", e);
    throw e;
  }
};
