import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { isValidTargetId } from "../../stats/stats_keys";
import { establishmentIdOf, recordEstablishmentStat } from "../../stats/stats_writer";

/**
 * users/{userId}/likes/{postId} créé → `likes` +1 sur l'établissement du post (spec statistiques pro §4.2).
 * Compte des évènements, pas un stock : chaque like créé ajoute 1.
 */
export default async (_snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const { userId, postId } = context.params;
  try {
    const estId = await establishmentIdOf("posts", postId);
    if (!isValidTargetId(estId)) return;
    await recordEstablishmentStat(estId, "likes", userId);
  } catch (e) {
    logger.error("[Error] onCreateLike: ", e);
    throw e;
  }
};
