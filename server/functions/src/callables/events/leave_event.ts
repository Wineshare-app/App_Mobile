import { firestore } from "firebase-admin";
import { type CallableRequest, HttpsError } from "../../runtime/firebase";
import { asDate } from "../../events/event_notifications";
import { leaveRefusal } from "../../events/event_leave";
import { isValidTargetId } from "../../stats/stats_keys";

interface LeaveData {
  eventId?: unknown;
}

/**
 * L'appelant se désinscrit de `eventId` : réservation supprimée, `vipCost` recrédité et `registeredCount` décrémenté dans UNE
 * transaction (mêmes règles que `refundAndRemove`, qui ne sait pas décrémenter le compteur). Refus `failed-precondition` si l'appelant
 * n'est pas inscrit (un second appel tombe ici) ou si l'évènement a commencé. Aucune notification.
 */
export default async (data: LeaveData | null, request: CallableRequest<LeaveData>) => {
  const uid = request.auth?.uid;
  if (uid == null) throw new HttpsError("unauthenticated", "leaveEvent : connexion requise");
  const eventId = data?.eventId;
  if (!isValidTargetId(eventId)) throw new HttpsError("invalid-argument", "leaveEvent : eventId invalide");
  const db = firestore();
  const eventRef = db.collection("events").doc(eventId);
  const userRef = db.collection("users").doc(uid);
  const reservationRef = userRef.collection("reservations").doc(eventId);
  await db.runTransaction(async (tx) => {
    const [event, reservation, user] = await Promise.all([tx.get(eventRef), tx.get(reservationRef), tx.get(userRef)]);
    if (!event.exists) throw new HttpsError("not-found", "leaveEvent : évènement introuvable");
    const refusal = leaveRefusal({ joined: reservation.exists, startAt: asDate(event.get("startAt")), now: new Date() });
    if (refusal != null) throw new HttpsError("failed-precondition", `leaveEvent : ${refusal}`);
    tx.delete(reservationRef);
    const cost = Number(reservation.get("vipCost")) || 0;
    if (cost > 0 && user.exists) tx.update(userRef, { "userData.vipPoints": firestore.FieldValue.increment(cost) });
    if ((Number(event.get("registeredCount")) || 0) > 0) tx.update(eventRef, { registeredCount: firestore.FieldValue.increment(-1) });
  });
  return { ok: true };
};
