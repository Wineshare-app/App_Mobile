import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, logger } from "../../runtime/firebase";
import { copyFields, identityToPropagate } from "../../profile/author_snapshot";

const BATCH_LIMIT = 500;

/**
 * users/{uid} d'un client : prénom, nom ou photo changés → recopiés dans `author` de ses posts et `sender` de ses
 * commentaires (collectionGroup : exemption d'index `commentary.sender.id` COLLECTION_GROUP). Aucune lecture si
 * rien n'a changé. Appelé par onWriteUserBadges pour ne pas doubler les invocations sur users/{uid}.
 * Écriture par lots successifs de `BATCH_LIMIT` documents ; `tool/backfill_authors.mjs` refait la recopie complète.
 */
export async function propagateAuthor(change: LegacyDocumentChange<firestore.DocumentSnapshot>): Promise<void> {
  const identity = identityToPropagate(change.before.data(), change.after.data());
  if (identity == null) return;
  const db = firestore();
  const uid = change.after.id;
  try {
    const [posts, comments] = await Promise.all([
      db.collection("posts").where("authorId", "==", uid).select().get(),
      db.collectionGroup("commentary").where("sender.id", "==", uid).select().get(),
    ]);
    const writes = [
      ...posts.docs.map((d) => ({ ref: d.ref, fields: copyFields("author", identity) })),
      ...comments.docs.map((d) => ({ ref: d.ref, fields: copyFields("sender", identity) })),
    ];
    for (let i = 0; i < writes.length; i += BATCH_LIMIT) {
      const batch = db.batch();
      for (const w of writes.slice(i, i + BATCH_LIMIT)) batch.update(w.ref, w.fields);
      await batch.commit();
    }
  } catch (e) {
    logger.error("[Error] onWriteUserBadges (identité auteur): ", e);
    throw e;
  }
}
