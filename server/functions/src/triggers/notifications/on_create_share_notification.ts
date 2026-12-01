import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { shareNotif } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";

/**
 * posts/{postId}/shares/{userId} créé → « a partagé votre publication » dans la liste (et en push) de l'auteur du post. Le client
 * écrit ce document (un par compte, `sharedAt` seul) après un partage abouti : c'est le seul moyen de savoir QUI a partagé, la
 * feuille de partage native n'attestant rien. Création seulement : repartager met à jour `sharedAt` sans renotifier, et l'id
 * `share-{postId}-{uid}` rend un rejeu inoffensif. Le nom et la photo viennent de `users/{userId}`. Les partages du seed sont ignorés.
 * Notification envoyée en une tentative ; le partage n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  if (snap.get("seed") === true) return;
  const { postId, userId } = context.params;
  try {
    const postAuthorId = (await firestore().collection("posts").doc(postId).get()).get("authorId");
    const actor = await loadActor(userId);
    if (actor == null) return logger.warn(`onCreateShareNotification : compte ${userId} introuvable, aucune notification`);
    const n = shareNotif({ postId, postAuthorId, actor });
    if (n != null) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreateShareNotification: ", e);
    throw e;
  }
};
