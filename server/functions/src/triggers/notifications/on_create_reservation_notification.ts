import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { eventJoinedNotif } from "../../notifications/notifications";
import { loadActor, notify } from "../../notifications/store";
import { isValidTargetId } from "../../stats/stats_keys";

/**
 * users/{uid}/reservations/{eventId} créé → « s'est inscrit à « titre » » dans la liste (et en push) du propriétaire de
 * l'établissement de l'évènement, sauf s'il est l'inscrit. Le titre et l'établissement viennent de `events/{eventId}`, le nom et
 * la photo de `users/{uid}` : la réservation, écrite par le client, n'est pas reprise. Évènement, compte ou propriétaire introuvable : rien.
 * L'id `event_joined-{eventId}-{uid}` rend un rejeu inoffensif. Notification envoyée en une tentative ; l'inscription n'en dépend pas.
 */
export default async (_snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const { userId, eventId } = context.params;
  if (!isValidTargetId(userId) || !isValidTargetId(eventId)) return;
  try {
    const event = await firestore().collection("events").doc(eventId).get();
    const establishmentId = event.get("establishmentId");
    if (!event.exists || !isValidTargetId(establishmentId)) return;
    const [establishment, actor] = await Promise.all([firestore().collection("establishments").doc(establishmentId).get(), loadActor(userId)]);
    if (actor == null) return logger.warn(`onCreateReservationNotification : compte ${userId} introuvable, aucune notification`);
    const n = eventJoinedNotif({ eventId, title: String(event.get("title") ?? ""), establishmentId, ownerId: establishment.get("ownerUid"), actor });
    if (n != null) await notify(n);
  } catch (e) {
    logger.error("[Error] onCreateReservationNotification: ", e);
    throw e;
  }
};
