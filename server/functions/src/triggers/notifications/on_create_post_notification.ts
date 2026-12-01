import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { postNotif } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";
import { isValidTargetId } from "../../stats/stats_keys";

/**
 * posts/{postId} créé → « a publié une dégustation chez vous » dans la liste (et en push) du propriétaire de
 * l'établissement (`establishments/{establishmentId}.ownerUid`), sauf s'il est l'auteur. Seuls `authorId` (les règles
 * l'imposent égal à l'uid de l'appelant), `establishmentId` et `description` sont repris du post : le nom et la photo
 * viennent de `users/{authorId}`, car le client écrit librement `author` (usurpation de nom, URL de photo arbitraire).
 * Compte, établissement ou propriétaire introuvable : rien (le compte, journalisé). Indépendant de `onCreatePostVisit` et
 * `onCreatePostReward`, qui écoutent le même document. Les posts du seed sont ignorés. L'id `post-{postId}` rend un rejeu inoffensif.
 * Notification envoyée en une tentative ; la publication n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  if (data.seed === true || !isValidTargetId(data.establishmentId) || !isValidTargetId(data.authorId)) return;
  const { postId } = context.params;
  try {
    const [establishment, actor] = await Promise.all([firestore().collection("establishments").doc(data.establishmentId).get(), loadActor(data.authorId)]);
    if (actor == null) return logger.warn(`onCreatePostNotification : compte ${data.authorId} introuvable, aucune notification`);
    const n = postNotif({ postId, establishmentId: data.establishmentId, ownerId: establishment.get("ownerUid"), authorId: data.authorId, actor, description: data.description });
    if (n != null) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreatePostNotification: ", e);
    throw e;
  }
};
