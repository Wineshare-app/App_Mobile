import { firestore } from "firebase-admin";
import { commentNotifId } from "../notifications/notifications";
import { isCommentEntry, replyCountAfterDelete } from "./comments";

/**
 * Suppression d'un commentaire côté Firestore (Admin SDK seul : les règles interdisent à un client de décrémenter
 * `replyCount` et d'écrire dans la boîte d'un autre). Fine couche ; les règles de décision vivent dans `comments.ts`.
 */

/** `sender.id` d'un commentaire (les règles l'imposent égal à l'uid de l'auteur) ; undefined s'il n'existe plus. */
export async function senderOf(postId: string, commentId: string): Promise<unknown> {
  return (await firestore().collection("posts").doc(postId).collection("commentary").doc(commentId).get()).get("sender.id");
}

/**
 * Décompte la suppression de `commentId` dans `posts/{postId}.replyCount`, une fois : la même transaction relit la trace
 * `posts/{postId}/deletedCommentary/{commentId}` et la crée avec le décrément, donc un évènement rejoué (livraison au
 * moins une fois, retry, doublon simultané) ne décrémente pas deux fois. L'absence du commentaire ne servirait pas de
 * garde : elle est la même au premier passage et au rejeu. Post disparu : rien à décompter, aucune trace.
 * @returns `authorId` du post, undefined s'il n'existe plus.
 */
export async function uncount(postId: string, commentId: string): Promise<unknown> {
  const db = firestore();
  const postRef = db.collection("posts").doc(postId);
  const doneRef = postRef.collection("deletedCommentary").doc(commentId);
  return db.runTransaction(async (tx) => {
    const [post, done] = await tx.getAll(postRef, doneRef);
    if (!post.exists) return undefined;
    if (!done.exists) {
      const current = post.get("replyCount");
      const next = replyCountAfterDelete(current);
      if (next !== current) tx.update(postRef, { replyCount: next });
      tx.create(doneRef, { at: firestore.FieldValue.serverTimestamp() });
    }
    return post.get("authorId");
  });
}

/**
 * Retire l'entrée du commentaire de la boîte de `to` ; sans effet si elle n'existe pas (ou plus), ou si elle n'est pas
 * celle de ce commentaire (même id mais autre publication ou autre auteur : voir `isCommentEntry`).
 */
export async function removeEntry(to: string, commentId: string, postId: string, senderId: unknown): Promise<void> {
  const ref = firestore().collection("users").doc(to).collection("notifications").doc(commentNotifId(commentId));
  if (isCommentEntry((await ref.get()).data(), postId, senderId)) await ref.delete();
}
