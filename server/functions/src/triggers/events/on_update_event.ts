import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, type LegacyEventContext, logger } from "../../runtime/firebase";
import { asDate, dateChanged, formatEventRange, startsInFuture, updatedBody } from "../../events/event_notifications";
import { notifyParticipants, participantsOf } from "../../events/event_participants";
import { eventNotif } from "../../notifications/notifications";
import { loadBrand } from "../../notifications/store";

/**
 * events/{eventId} modifié → si le début ou la fin a changé et que l'évènement est à venir, ses inscrits sont
 * notifiés (spec cycle de vie §2.2). Chaque réservation client incrémente `registeredCount` et déclenche ce
 * trigger : le filtre sur les dates sort aussitôt.
 */
export default async (change: LegacyDocumentChange<firestore.DocumentSnapshot>, context: LegacyEventContext) => {
  const dates = (s: firestore.DocumentSnapshot) => ({ startAt: asDate(s.get("startAt")), endAt: asDate(s.get("endAt")) });
  const before = dates(change.before);
  const after = dates(change.after);
  if (!dateChanged(before, after) || !startsInFuture(after.startAt, new Date())) return;
  const eventId = context.params.eventId;
  try {
    const uids = [...new Set((await participantsOf(eventId)).map((p) => p.uid))];
    if (uids.length === 0) return;
    const title = String(change.after.get("title") ?? "");
    const body = updatedBody(title, formatEventRange(after.startAt as Date, after.endAt));
    const establishmentId = change.after.get("establishmentId");
    const brand = await loadBrand(establishmentId, change.after.get("establishmentName"));
    // L'instant de l'écriture fait l'id de l'entrée : un rejeu retrouve la même, une nouvelle date en crée une nouvelle.
    const entry = eventNotif({ type: "event_updated", eventId, establishmentId, brand, body, tsMillis: change.after.updateTime?.toMillis() ?? Date.now() });
    await notifyParticipants(uids, "Évènement modifié", body, "event_updated", eventId, entry);
  } catch (e) {
    logger.error("[Error] onUpdateEvent: ", e);
    throw e;
  }
};
