import { firestore } from "firebase-admin";
import { logger } from "../../runtime/firebase";
import { asDate, formatEventRange } from "../../events/event_notifications";
import { notifyParticipants, participantsOf } from "../../events/event_participants";
import { reminderNotif, reminderWindow } from "../../notifications/notifications";
import { loadBrand } from "../../notifications/store";

/**
 * Fonction planifiée (toutes les heures) : rappel « a lieu dans 24 h » dans la liste (et en push) de chaque inscrit des évènements
 * qui commencent dans 23 à 25 heures (`reminderWindow`). La fenêtre est plus large que le pas : un évènement y passe deux fois,
 * l'id `event_reminder-{évènement}` (création idempotente) évite le doublon et un passage manqué est rattrapé. Évènement sans
 * inscrit, sans date ou du seed : rien. Un évènement qui échoue n'empêche pas les autres.
 */
export default async (): Promise<void> => {
  const now = new Date();
  const { from, to } = reminderWindow(now);
  const events = await firestore().collection("events").where("startAt", ">=", from).where("startAt", "<", to).get();
  for (const doc of events.docs) {
    const data = doc.data();
    const start = asDate(data.startAt);
    if (data.seed === true || start == null) continue;
    try {
      const participants = await participantsOf(doc.id);
      if (participants.length === 0) continue;
      const brand = await loadBrand(data.establishmentId, data.establishmentName);
      const title = typeof data.title === "string" && data.title.trim() !== "" ? data.title.trim() : "votre évènement";
      const entry = reminderNotif({ eventId: doc.id, brand, title, range: formatEventRange(start, asDate(data.endAt)) });
      await notifyParticipants(participants.map((p) => p.uid), entry.doc.title, entry.doc.body, "event_reminder", doc.id, entry);
    } catch (e) {
      logger.error(`[Error] eventReminders (${doc.id}): `, e);
    }
  }
};
