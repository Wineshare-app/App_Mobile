import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { followNotif } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";

/**
 * users/{userId}/followers/{followerUid} créé → « s'est abonné à votre profil » dans la liste (et en push) de `userId`.
 * Le miroir `followers/{abonné}` est écrit par l'abonné lui-même (voir FollowRepository). L'id `follow-{suivi}-{abonné}` fait qu'un
 * désabonnement puis un réabonnement ne renotifie pas. Notification envoyée en une tentative ; l'abonnement n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  if (snap.get("seed") === true) return;
  const { userId, followerUid } = context.params;
  try {
    const actor = await loadActor(followerUid);
    if (actor == null) return logger.warn(`onCreateFollowerNotification : compte ${followerUid} introuvable, aucune notification`);
    const n = followNotif({ followedId: userId, actor });
    if (n != null) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreateFollowerNotification: ", e);
    throw e;
  }
};
