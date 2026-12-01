import { firestore } from "firebase-admin";
import { parisDayKey, parisMonthKey, type StatField } from "./stats_keys";

/**
 * +1 sur `field` dans establishments/{estId}/stats/d-<jour> ET m-<mois> (Europe/Paris), en un seul batch.
 * Rien n'est écrit si l'établissement n'existe pas (un identifiant inventé ne crée pas de stats orphelines)
 * ni si l'acteur en est le propriétaire : le pro qui consulte sa propre fiche ne gonfle pas ses chiffres.
 * @returns true si l'incrément a été écrit.
 */
export async function recordEstablishmentStat(estId: string, field: StatField, actorUid: string | undefined, now: Date = new Date()): Promise<boolean> {
  const db = firestore();
  const establishment = db.collection("establishments").doc(estId);
  const snap = await establishment.get();
  if (!snap.exists) return false;
  if (actorUid != null && actorUid === snap.get("ownerUid")) return false;

  const day = parisDayKey(now);
  const month = parisMonthKey(now);
  const plusOne = firestore.FieldValue.increment(1);
  const stats = establishment.collection("stats");
  const batch = db.batch();
  batch.set(stats.doc(`d-${day}`), { date: day, [field]: plusOne }, { merge: true });
  batch.set(stats.doc(`m-${month}`), { date: month, [field]: plusOne }, { merge: true });
  await batch.commit();
  return true;
}

/** `establishmentId` d'un document (events, promotions, posts) ; "" s'il est absent ou n'est pas une chaîne. */
export async function establishmentIdOf(collection: string, id: string): Promise<string> {
  const snap = await firestore().collection(collection).doc(id).get();
  const value = snap.get("establishmentId");
  return typeof value === "string" ? value : "";
}
