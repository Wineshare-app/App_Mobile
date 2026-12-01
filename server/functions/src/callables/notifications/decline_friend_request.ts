import { firestore } from "firebase-admin";
import { type CallableRequest, HttpsError, logger } from "../../runtime/firebase";
import { declineTarget, declinedNotif, pairIdOf } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";
import { isValidTargetId } from "../../stats/stats_keys";

interface DeclineData {
  uid?: unknown;
}

/**
 * Le destinataire d'une demande d'ami la REFUSE : le document `friendships/{paire}` est supprimé (comme avant, quand le client le
 * supprimait) et l'expéditeur reçoit « a refusé votre demande d'ami » dans sa liste. Annuler, retirer et bloquer restent des
 * suppressions côté client, sans notification : seule cette callable sait que c'est un REFUS, parce qu'elle vérifie que l'appelant
 * est bien le destinataire d'une demande EN ATTENTE (`declineTarget`). Un refus que l'expéditeur falsifierait ou qui vise une
 * autre paire ne supprime ni ne notifie rien.
 * `uid` = l'autre compte (l'expéditeur). Rejouable : sans demande en attente (déjà refusée, annulée, acceptée) → `{declined: false}`.
 * La notification est secondaire : son échec est journalisé, le refus, lui, a bien eu lieu.
 */
export default async (data: DeclineData | null, request: CallableRequest<DeclineData>) => {
  const caller = request.auth?.uid;
  if (caller == null) throw new HttpsError("unauthenticated", "declineFriendRequest : connexion requise");
  const other = data?.uid;
  if (!isValidTargetId(other) || other === caller) throw new HttpsError("invalid-argument", "declineFriendRequest : uid invalide");
  const pairId = pairIdOf(caller, other);
  const ref = firestore().collection("friendships").doc(pairId);
  const declined = await firestore().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (declineTarget(snap.data(), caller) !== other) return false;
    tx.delete(ref);
    return true;
  });
  if (!declined) return { declined: false };
  try {
    const actor = await loadActor(caller);
    if (actor == null) logger.warn(`declineFriendRequest : compte ${caller} introuvable, aucune notification`);
    else await notify(declinedNotif({ pairId, actor, to: other }));
  } catch (e) {
    logger.error("[Error] declineFriendRequest (notification): ", e);
  }
  return { declined: true };
};
