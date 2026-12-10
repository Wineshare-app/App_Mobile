import { firestore } from "firebase-admin";
import { type AccountState, type Decision, type LastEvent, type Subscription, type Update, founderField, inheritedUntil, isStale } from "./premium";

/**
 * Écriture de l'abonnement (Admin SDK seul : les règles ferment `users/{uid}/metadata/subscription` et les champs
 * `premium`/`premiumUntil` des fiches aux clients). Fine couche autour de Firestore ; les règles de décision vivent
 * dans `premium.ts`.
 */

const untilOf = (sub: Subscription): firestore.Timestamp | null => (sub.premiumUntilMs == null ? null : firestore.Timestamp.fromMillis(sub.premiumUntilMs));

function lastEventOf(data: firestore.DocumentData | undefined): LastEvent | null {
  return typeof data?.lastEventMs === "number" && typeof data.lastEventId === "string" ? { lastEventMs: data.lastEventMs, lastEventId: data.lastEventId } : null;
}

/** L'état lu d'un compte : son dernier évènement et, s'il est encore Premium, sa date de fin. */
function stateOf(data: firestore.DocumentData | undefined): AccountState {
  return { last: lastEventOf(data), premiumUntilMs: data?.premium === true && data.premiumUntil instanceof firestore.Timestamp ? data.premiumUntil.toMillis() : null };
}

const subscriptionRef = (db: firestore.Firestore, uid: string) => db.collection("users").doc(uid).collection("metadata").doc("subscription");
const establishmentsOf = (db: firestore.Firestore, uid: string) => db.collection("establishments").where("ownerUid", "==", uid);

/**
 * Écrit l'abonnement et recopie `premium`/`premiumUntil` sur les fiches déjà lues du compte. `founder` n'est écrit que s'il est
 * vrai, et l'abonnement est écrit en fusion : le badge, à vie, survit aux évènements suivants (tous les autres champs sont réécrits à chaque fois).
 */
export function writeSubscription(tx: firestore.Transaction, ref: firestore.DocumentReference, establishments: firestore.QueryDocumentSnapshot[], sub: Subscription): void {
  const premiumUntil = untilOf(sub);
  tx.set(ref, {
    premium: sub.premium,
    premiumUntil,
    willRenew: sub.willRenew,
    store: sub.store,
    environment: sub.environment,
    lastEventMs: sub.lastEventMs,
    lastEventId: sub.lastEventId,
    ...founderField(sub.founder),
  }, { merge: true });
  for (const establishment of establishments) tx.update(establishment.ref, { premium: sub.premium, premiumUntil, ...founderField(sub.founder) });
}

/**
 * Écrit `users/{uid}/metadata/subscription` et `premium`/`premiumUntil` (et `founder` s'il est vrai) de chaque fiche dont `ownerUid == uid`, dans une
 * transaction qui relit l'abonnement : un rejeu ou un évènement plus ancien que le dernier traité n'écrit rien, et deux
 * évènements simultanés ne s'écrasent pas. Sans fiche, seul l'abonnement est écrit.
 * @returns false si l'évènement était sans effet.
 */
export async function applyUpdate({ uid, sub }: Update): Promise<boolean> {
  const db = firestore();
  const ref = subscriptionRef(db, uid);
  return db.runTransaction(async (tx) => {
    const [current, establishments] = await Promise.all([tx.get(ref), tx.get(establishmentsOf(db, uid))]);
    if (isStale(lastEventOf(current.data()), sub)) return false;
    writeSubscription(tx, ref, establishments.docs, sub);
    return true;
  });
}

/**
 * Transfert : UNE transaction lit les abonnements et les fiches de tous les comptes en jeu, laisse `decideFrom` décider
 * sur cet état, puis écrit. La révocation des sources et l'octroi aux bénéficiaires sont ainsi atomiques : un abonnement
 * ne reste jamais ouvert aux deux titulaires parce qu'une des deux étapes a été écartée ou a échoué.
 * @returns la décision appliquée.
 */
export async function applyTransfer(uids: string[], decideFrom: (states: Map<string, AccountState>) => Decision): Promise<Decision> {
  const db = firestore();
  return db.runTransaction(async (tx) => {
    // Toutes les lectures d'abord (Firestore interdit une lecture après une écriture).
    const subs = await tx.getAll(...uids.map((uid) => subscriptionRef(db, uid)));
    const owned = new Map<string, firestore.QueryDocumentSnapshot[]>();
    for (const uid of uids) owned.set(uid, (await tx.get(establishmentsOf(db, uid))).docs);
    const decision = decideFrom(new Map(uids.map((uid, i) => [uid, stateOf(subs[i].data())])));
    for (const { uid, sub } of decision.updates) writeSubscription(tx, subscriptionRef(db, uid), owned.get(uid) ?? [], sub);
    return decision;
  });
}

/**
 * Fiche créée après l'achat : recopie `premium`/`premiumUntil` (et `founder` s'il est vrai) de l'abonnement de son propriétaire (le webhook ne touche que les
 * fiches déjà existantes). Tout est relu dans une transaction : une fiche déjà Premium (webhook concurrent) ou qui n'appartient
 * plus à `uid` n'est pas réécrite.
 * @returns true si la fiche est devenue Premium.
 */
export async function inheritSubscription(establishment: firestore.DocumentReference, uid: string, nowMs: number): Promise<boolean> {
  const db = firestore();
  return db.runTransaction(async (tx) => {
    const [fiche, current] = await Promise.all([tx.get(establishment), tx.get(subscriptionRef(db, uid))]);
    if (!fiche.exists || fiche.get("ownerUid") !== uid || fiche.get("premium") === true) return false;
    const data = current.data();
    const until = inheritedUntil(data?.premium, data?.premiumUntil instanceof firestore.Timestamp ? data.premiumUntil.toMillis() : null, nowMs);
    if (until == null) return false;
    tx.update(establishment, { premium: true, premiumUntil: firestore.Timestamp.fromMillis(until), ...founderField(data?.founder) });
    return true;
  });
}

/** `revenuecat.acceptSandbox` de `app_config/metadata` : fermé tant que le champ est absent ou différent de `true`. */
export async function acceptSandbox(): Promise<boolean> {
  return (await firestore().collection("app_config").doc("metadata").get()).get("revenuecat.acceptSandbox") === true;
}
