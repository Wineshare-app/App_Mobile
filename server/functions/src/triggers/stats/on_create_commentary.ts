import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { isValidTargetId } from "../../stats/stats_keys";
import { establishmentIdOf, recordEstablishmentStat } from "../../stats/stats_writer";

/**
 * posts/{postId}/commentary/{commentaryId} créé → `comments` +1 sur l'établissement du post, réponses comprises
 * (elles vivent dans la même sous-collection). Les documents du seed (`seed: true`) sont ignorés : un re-seed sur
 * une base vierge ajouterait sinon 4 commentaires au Barav.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  if (data.seed === true) return;
  const actor = typeof data.sender?.id === "string" ? (data.sender.id as string) : undefined;
  try {
    const estId = await establishmentIdOf("posts", context.params.postId);
    if (!isValidTargetId(estId)) return;
    await recordEstablishmentStat(estId, "comments", actor);
  } catch (e) {
    logger.error("[Error] onCreateCommentary: ", e);
    throw e;
  }
};
