import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { commentNotifs } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";

/**
 * posts/{postId}/commentary/{commentaryId} créé → « a laissé un commentaire » à l'auteur du post et, pour une réponse
 * (`metadata.replyTo.commentId`), « a répondu à votre commentaire » à l'auteur du commentaire parent (lu dans
 * `commentary/{commentId}.sender.id`). Seul `sender.id` est repris du commentaire (les règles l'imposent égal à l'uid
 * de l'appelant) : le nom et la photo viennent de `users/{sender.id}`, car le client écrit librement le reste du `sender`
 * (usurpation de nom, URL de photo arbitraire). Compte introuvable : rien, journalisé. Indépendant de `onCreateCommentary`
 * (statistiques). Les commentaires du seed sont ignorés.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  if (data.seed === true || typeof data.sender?.id !== "string") return;
  const { postId, commentaryId } = context.params;
  const parentId: unknown = data.metadata?.replyTo?.commentId;
  try {
    const db = firestore();
    const [post, parent, actor] = await Promise.all([
      db.collection("posts").doc(postId).get(),
      typeof parentId === "string" && parentId !== "" ? db.collection("posts").doc(postId).collection("commentary").doc(parentId).get() : undefined,
      loadActor(data.sender.id),
    ]);
    if (actor == null) return logger.warn(`onCreateCommentNotification : compte ${data.sender.id} introuvable, aucune notification`);
    const out = commentNotifs({
      postId,
      commentId: commentaryId,
      postAuthorId: post.get("authorId"),
      parentAuthorId: parent?.get("sender.id"),
      actor,
      text: data.commentary,
    });
    for (const n of out) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreateCommentNotification: ", e);
    throw e;
  }
};
