import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { asDate, cancelledBody, startsInFuture } from "../../events/event_notifications";
import { notifyParticipants, participantsOf, refundAndRemove } from "../../events/event_participants";
import { eventNotif } from "../../notifications/notifications";
import { loadBrand } from "../../notifications/store";

/**
 * events/{eventId} supprimé → pour un évènement À VENIR (jugé à l'instant de la suppression, `context.time`,
 * pas à l'exécution : sinon un rejeu tardif près de `startAt` ignorerait les remboursements restants) : chaque
 * réservation est retirée et son coût recrédité (transaction idempotente), puis les inscrits sont notifiés
 * (spec cycle de vie §2.1). Un évènement déjà commencé ne rembourse ni ne notifie personne.
 * Retry activé (`triggers/index.ts`) : `refundAndRemove` est idempotente, un échec partiel est donc rejoué.
 */
export default async (snap: firestore.DocumentSnapshot, context: LegacyEventContext) => {
  const eventId = context.params.eventId;
  const deletedAt = new Date(context.time ?? Date.now());
  if (!startsInFuture(asDate(snap.get("startAt")), deletedAt)) return;
  const title = String(snap.get("title") ?? "");
  try {
    const byCost = new Map<number, string[]>();
    for (const p of await participantsOf(eventId)) {
      const cost = await refundAndRemove(p);
      if (cost == null) continue;
      byCost.set(cost, [...(byCost.get(cost) ?? []), p.uid]);
    }
    if (byCost.size === 0) return;
    const establishmentId = snap.get("establishmentId");
    const brand = await loadBrand(establishmentId, snap.get("establishmentName"));
    for (const [cost, uids] of byCost) {
      const body = cancelledBody(title, cost);
      const entry = eventNotif({ type: "event_cancelled", eventId, establishmentId, brand, body, tsMillis: deletedAt.getTime() });
      await notifyParticipants(uids, "Évènement annulé", body, "event_cancelled", eventId, entry);
    }
  } catch (e) {
    logger.error("[Error] onDeleteEvent: ", e);
    throw e;
  }
};
