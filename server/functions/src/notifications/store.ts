import { firestore } from "firebase-admin";
import { type Actor, type Addressed, type Brand, type Notif, actorOf, brandOf, isAlreadyExists, pushOf } from "./notifications";

/**
 * Écriture des notifications internes (Admin SDK seul : les règles interdisent toute création côté client).
 * Fine couche autour de Firestore ; le contenu et les règles de décision vivent dans `notifications.ts`.
 */

/** `create` à id déterministe : un doublon (rejeu, j'aime retiré puis remis) est ignoré. @returns true si l'entrée vient d'être créée. */
export async function createEntry(to: string, n: Notif): Promise<boolean> {
  try {
    await firestore().collection("users").doc(to).collection("notifications").doc(n.id).create({ ...n.doc, sendAt: firestore.FieldValue.serverTimestamp() });
    return true;
  } catch (e) {
    if (isAlreadyExists(e)) return false;
    throw e;
  }
}

/** Entrée de liste puis, si le type en prévoit un, push par le document racine `notifications` — jamais pour un doublon. */
export async function notify({ to, notif }: Addressed): Promise<void> {
  if (!(await createEntry(to, notif)) || !notif.push) return;
  await firestore().collection("notifications").add({ ...pushOf(to, notif), createdAt: firestore.FieldValue.serverTimestamp() });
}

/** Destinataires d'un push par document `notifications` (même plafond que la règle appliquée aux clients). */
const PUSH_BATCH = 50;

/**
 * La même entrée dans la boîte de chaque destinataire (id identique, création idempotente), puis, si le type en prévoit un,
 * un push groupé par paquet de {@link PUSH_BATCH}, aux SEULS destinataires dont l'entrée vient d'être créée : un rejeu ne renotifie pas.
 */
export async function notifyMany(to: string[], n: Notif): Promise<void> {
  const created = (await Promise.all(to.map(async (uid) => ((await createEntry(uid, n)) ? uid : null)))).filter((uid): uid is string => uid != null);
  if (!n.push) return;
  for (let i = 0; i < created.length; i += PUSH_BATCH) {
    const ids = created.slice(i, i + PUSH_BATCH);
    await firestore().collection("notifications").add({ ...pushOf(ids[0], n), sendToIds: ids, createdAt: firestore.FieldValue.serverTimestamp() });
  }
}

/** L'auteur d'une action d'après `users/{uid}` (document de confiance, pas les champs recopiés par le client) ; null si le compte n'existe pas. */
export async function loadActor(uid: string): Promise<Actor | null> {
  const user = await firestore().collection("users").doc(uid).get();
  return user.exists ? actorOf(uid, user.data()) : null;
}

/** Nom, logo et propriétaire de la fiche qui signe une notification d'évènement ; repli sur le nom porté par l'évènement. */
export async function loadBrand(establishmentId: unknown, fallbackName: unknown): Promise<Brand> {
  const doc = typeof establishmentId === "string" && establishmentId !== "" ? await firestore().collection("establishments").doc(establishmentId).get() : undefined;
  return brandOf(doc?.data(), fallbackName);
}
