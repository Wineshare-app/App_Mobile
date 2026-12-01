import { firestore } from "firebase-admin";
import { type Notif } from "../notifications/notifications";
import { createEntry } from "../notifications/store";

export interface Participant {
  ref: firestore.DocumentReference;
  uid: string;
}

/**
 * Inscrits d'un évènement : `users/{uid}/reservations/{eventId}` portent le champ `eventId`.
 * Requête de groupe : exige l'override d'index `reservations.eventId` (COLLECTION_GROUP) de firestore.indexes.json.
 * Ne garde que les réservations dont le grand-parent est bien `users` (une future collection homonyme
 * `X/{id}/reservations` ne doit pas être remboursée/créditée sur `users/{id}`).
 */
export async function participantsOf(eventId: string): Promise<Participant[]> {
  const snap = await firestore().collectionGroup("reservations").where("eventId", "==", eventId).get();
  return snap.docs
    .map((d) => ({ ref: d.ref, uid: d.ref.parent.parent?.id ?? "" }))
    .filter((p) => p.uid !== "" && p.ref.parent.parent?.parent.id === "users");
}

/**
 * Supprime la réservation et recrédite son `vipCost`, dans UNE transaction : un trigger rejoué ne retrouve
 * plus la réservation et ne recrédite pas une seconde fois.
 * Un compte supprimé (`onDeleteUser` ne purge pas `reservations`) laisse une réservation orpheline : elle est
 * quand même retirée, mais ni créditée ni notifiée — un `set(merge)` recréerait `users/{uid}` et déclencherait
 * `onCreateUser` (mail de bienvenue) sur un compte qui n'existe plus.
 * @returns le coût recrédité (0 pour un évènement gratuit), ou null si la réservation avait déjà disparu ou
 * si le compte a été supprimé (aucun remboursement, aucune notification).
 */
export async function refundAndRemove(p: Participant): Promise<number | null> {
  const db = firestore();
  const userRef = db.collection("users").doc(p.uid);
  return db.runTransaction(async (tx) => {
    // Toutes les lectures avant toute écriture (contrainte des transactions Firestore).
    const [snap, user] = await Promise.all([tx.get(p.ref), tx.get(userRef)]);
    if (!snap.exists) return null;
    tx.delete(p.ref);
    if (!user.exists) return null; // compte supprimé : ni recrédit ni notification
    const cost = Number(snap.get("vipCost")) || 0;
    if (cost > 0) {
      tx.update(userRef, { "userData.vipPoints": firestore.FieldValue.increment(cost) });
    }
    return cost;
  });
}

/**
 * Entrée de liste (`users/{uid}/notifications/{id}`, id identique pour tous les inscrits, create idempotent) pour chacun,
 * puis un document `notifications` envoyé en push par le trigger existant `onCreateNotification` ; `metadata.route`
 * et `metadata.notificationId` permettent au client d'ouvrir la destination. Le push ne part qu'aux inscrits dont l'entrée
 * vient d'être créée : un rejeu ne renotifie pas. Aucun destinataire → rien.
 */
export async function notifyParticipants(sendToIds: string[], title: string, body: string, type: "event_updated" | "event_cancelled" | "event_reminder", eventId: string, entry: Notif): Promise<void> {
  if (sendToIds.length === 0) return;
  const created = await Promise.all(sendToIds.map(async (uid) => ((await createEntry(uid, entry)) ? uid : null)));
  const fresh = created.filter((uid): uid is string => uid != null);
  if (fresh.length === 0) return;
  await firestore().collection("notifications").add({
    sendToIds: fresh,
    title,
    body,
    type,
    toTopic: false,
    topic: "",
    metadata: { eventId, route: entry.doc.route, notificationId: entry.id },
    createdAt: firestore.FieldValue.serverTimestamp(),
  });
}
