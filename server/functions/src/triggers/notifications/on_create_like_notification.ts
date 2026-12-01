import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { likeNotif } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";

/**
 * users/{userId}/likes/{postId} créé → « a aimé votre publication » dans la liste (et en push) de l'auteur du post.
 * Indépendant de `onCreateLike` (statistiques). Les likes du seed (`seed: true`) sont ignorés. L'id `like-{postId}-{uid}`
 * fait qu'un like retiré puis remis ne renotifie pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  if (snap.get("seed") === true) return;
  const { userId, postId } = context.params;
  try {
    const postAuthorId = (await firestore().collection("posts").doc(postId).get()).get("authorId");
    const actor = await loadActor(userId);
    if (actor == null) return logger.warn(`onCreateLikeNotification : compte ${userId} introuvable, aucune notification`);
    const n = likeNotif({ postId, postAuthorId, actor });
    if (n != null) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreateLikeNotification: ", e);
    throw e;
  }
};
