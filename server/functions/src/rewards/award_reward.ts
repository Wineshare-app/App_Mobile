import { firestore } from "firebase-admin";
import { logger } from "../runtime/firebase";
import { type RewardSpec, capOf } from "./rewards";

/**
 * Crédite les points VIP de `reward` à `uid` et l'inscrit dans users/{uid}/rewards/{id}, dans UNE transaction.
 * Idempotent : l'id est déterministe, donc un retry ou une double écriture ne crédite pas deux fois. Compte
 * supprimé : rien. `balanceBefore` (solde avant le gain) alimente le « 320 → 370 » de la modale. Retourne
 * true si le crédit a eu lieu. Seul le serveur crédite : les règles interdisent au client d'augmenter `vipPoints`.
 * Plafond (`capOf`) : un compteur `users/{uid}/rewardCounters/{id}` est lu et incrémenté dans la MÊME transaction, donc deux
 * crédits simultanés ne dépassent pas la limite ; le rejeu d'un crédit déjà fait ne consomme rien (l'idempotence est
 * testée avant). Le compteur est fermé aux clients (aucune règle). [now] sert au jour de Paris du plafond journalier.
 */
export async function awardReward(uid: string, reward: RewardSpec, now: Date = new Date()): Promise<boolean> {
  const db = firestore();
  const user = db.collection("users").doc(uid);
  const entry = user.collection("rewards").doc(reward.id);
  const cap = capOf(reward, now);
  const counter = cap === undefined ? undefined : user.collection("rewardCounters").doc(cap.counterId);
  let capped = false;
  const credited = await db.runTransaction(async (tx) => {
    capped = false; // la transaction peut être rejouée
    const [done, account] = await Promise.all([tx.get(entry), tx.get(user)]);
    if (done.exists || !account.exists) return false;
    if (cap !== undefined && counter !== undefined) {
      const used: unknown = (await tx.get(counter)).get("count");
      if (typeof used === "number" && used >= cap.max) {
        capped = true;
        return false;
      }
      tx.set(counter, { count: firestore.FieldValue.increment(1) }, { merge: true });
    }
    const balance: unknown = account.get("userData.vipPoints");
    tx.update(user, { "userData.vipPoints": firestore.FieldValue.increment(reward.points) });
    tx.create(entry, {
      kind: reward.kind,
      points: reward.points,
      ...(reward.count === undefined ? {} : { count: reward.count }),
      balanceBefore: typeof balance === "number" ? balance : 0,
      shown: !reward.modal, // sans modale : déjà « vue », la file du client ne la remonte pas
      createdAt: firestore.FieldValue.serverTimestamp(),
    });
    return true;
  });
  if (capped) logger.info(`[rewards] plafond atteint : ${reward.id} non crédité à ${uid}`);
  return credited;
}
