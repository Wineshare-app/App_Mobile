import { firestore } from "firebase-admin";
import type { ClaimResult } from "./claim";

/**
 * Rattache la fiche à `uid` si elle n'a pas de propriétaire. Une seule transaction relit la fiche : deux validations simultanées pour la
 * même fiche ne la donnent jamais à deux comptes. Seuls `ownerUid` et `updatedAt` sont écrits (les règles interdisent au pro de poser `ownerUid`).
 */
export async function attachEstablishment(uid: string, establishmentId: string): Promise<ClaimResult> {
  const db = firestore();
  const ref = db.doc(`establishments/${establishmentId}`);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return "NOT_FOUND";
    const owner = snap.get("ownerUid");
    if (owner === uid) return "ATTACHED";
    if (typeof owner === "string" && owner !== "") return "ALREADY_OWNED";
    tx.update(ref, { ownerUid: uid, updatedAt: firestore.FieldValue.serverTimestamp() });
    return "ATTACHED";
  });
}

/** `claimResult` du dossier `kyb/{uid}` (Admin SDK : les règles le ferment au pro). */
export async function recordClaimResult(uid: string, result: ClaimResult): Promise<void> {
  await firestore().doc(`kyb/${uid}`).update({ claimResult: result });
}
