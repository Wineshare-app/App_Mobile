import { firestore } from "firebase-admin";
import { logger } from "../../runtime/firebase";
import { visitOf } from "../../profile/badge_xp";

/**
 * posts/{postId} créé → établissement visité par l'auteur : marqueur users/{uid}/visitedEstablishments/{estId}
 * + `userData.establishmentCount` +1, une seule fois par établissement (spec profil v2 §3.2). Le marqueur, lu
 * dans la transaction, rend le trigger idempotent.
 * Écriture en une tentative ; la publication n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot) => {
  const visit = visitOf(snap.data());
  if (visit == null) return;
  const db = firestore();
  const user = db.collection("users").doc(visit.authorId);
  const marker = user.collection("visitedEstablishments").doc(visit.establishmentId);
  try {
    await db.runTransaction(async (tx) => {
      if ((await tx.get(marker)).exists) return;
      tx.set(marker, { createdAt: firestore.FieldValue.serverTimestamp() });
      tx.set(user, { userData: { establishmentCount: firestore.FieldValue.increment(1) } }, { merge: true });
    });
  } catch (e) {
    logger.error("[Error] onCreatePostVisit: ", e);
    throw e;
  }
};
