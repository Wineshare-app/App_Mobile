import { firestore, storage } from "firebase-admin";
import { type Edit } from "./mux";

/**
 * Écriture des champs Mux d'un post (Admin SDK seul : les règles ne laissent aux clients que les compteurs d'un post).
 * Fine couche autour de Firestore ; les transitions vivent dans `mux.ts`.
 */

/** Nom du bucket Storage par défaut du projet (celui des URL de téléchargement des vidéos de posts). */
export const bucketName = (): string => storage().bucket().name;

/**
 * Applique `edit` au tableau `media` de `posts/{postId}` dans une transaction : la décision se prend sur l'état LU, pas sur
 * l'évènement, et deux évènements simultanés (création, webhook) ne s'écrasent pas.
 * @returns null si le post a été écrit, sinon la raison de n'avoir rien écrit (rejeu, évènement périmé, post disparu).
 */
export async function editMedia(postId: string, edit: (media: unknown) => Edit): Promise<string | null> {
  const db = firestore();
  const ref = db.collection("posts").doc(postId);
  return db.runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    if (!snap.exists) return "post-missing";
    const result = edit(snap.get("media"));
    if ("skip" in result) return result.skip;
    tx.update(ref, { media: result.write });
    return null;
  });
}
