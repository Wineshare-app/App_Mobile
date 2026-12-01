import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, type LegacyEventContext, logger } from "../../runtime/firebase";
import { friendNotif, friendshipEvent } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";

/**
 * friendships/{pairId} écrit → demande d'ami au destinataire (`to`) à la création en `pending`, « a accepté votre demande »
 * à l'expéditeur (`from`) au passage `pending` → `accepted`. Refuser ou annuler SUPPRIME le document : rien.
 * Pas de push serveur : le client envoie déjà celui des amis (`friend_request`).
 */
export default async (change: LegacyDocumentChange<firestore.DocumentSnapshot>, context: LegacyEventContext) => {
  const event = friendshipEvent(change.before.data(), change.after.data());
  if (event == null) return;
  try {
    const actor = await loadActor(event.actorId);
    if (actor == null) return logger.warn(`onWriteFriendshipNotification : compte ${event.actorId} introuvable, aucune notification`);
    await notify(friendNotif({ type: event.type, pairId: context.params.pairId, actor, to: event.to }));
  } catch (e) {
    logger.error("[Error] onWriteFriendshipNotification: ", e);
    throw e;
  }
};
