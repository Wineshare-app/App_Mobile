import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, logger } from "../../runtime/firebase";
import { aggregateOf, noteOf, sameAggregate, targetsOf } from "../../reviews/rating";

type PostChange = LegacyDocumentChange<firestore.DocumentSnapshot>;

/**
 * posts/{postId} écrit → `rating` et `reviewsCount` de l'établissement recalculés depuis toutes ses publications
 * publiées (une note par publication : `establishmentRating`, sinon `rating`). Recalcul complet donc idempotent
 * (retry sûr) ; seul `establishments` est écrit, pas de boucle. Sortie sans lecture si ni le lieu ni la note ne changent.
 * Fiche absente : rien (pas de fiche fantôme). Valeurs identiques : rien (pas de réindexation Algolia inutile).
 */
async function recompute(id: string) {
  const db = firestore();
  const est = db.collection("establishments").doc(id);
  const posts = db.collection("posts").where("establishmentId", "==", id).where("status", "==", "published").select("rating", "establishmentRating");
  await db.runTransaction(async (tx) => {
    const [estSnap, postsSnap] = await Promise.all([tx.get(est), tx.get(posts)]);
    if (!estSnap.exists) return;
    const agg = aggregateOf(postsSnap.docs.map((d) => noteOf(d.data())).filter((n): n is number => n !== null));
    if (sameAggregate(estSnap.data() ?? {}, agg)) return;
    tx.update(est, { ...agg });
  });
}

export default async (change: PostChange) => {
  const ids = targetsOf(change.before.data(), change.after.data());
  try {
    for (const id of ids) await recompute(id);
  } catch (e) {
    logger.error("[Error] onWritePostRating: ", e);
    throw e;
  }
};
