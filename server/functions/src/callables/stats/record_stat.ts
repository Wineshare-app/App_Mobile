import { type CallableRequest, HttpsError } from "../../runtime/firebase";
import { fieldForMetric, isValidTargetId } from "../../stats/stats_keys";
import { establishmentIdOf, recordEstablishmentStat } from "../../stats/stats_writer";

interface RecordStatData {
  metric?: unknown;
  targetId?: unknown;
}

/**
 * Vues et clics émis par l'app client (spec statistiques pro §4.1). Appel non authentifié accepté : les invités comptent.
 * L'établissement est résolu PAR LE SERVEUR pour les évènements et les promotions, jamais sur la foi du client.
 */
export default async (data: RecordStatData | null, request: CallableRequest<RecordStatData>) => {
  const field = fieldForMetric(data?.metric);
  const targetId = data?.targetId;
  if (field == null || !isValidTargetId(targetId)) {
    throw new HttpsError("invalid-argument", "recordStat : metric ou targetId invalide");
  }
  const estId =
    data?.metric === "eventView" ? await establishmentIdOf("events", targetId)
    : data?.metric === "promoView" ? await establishmentIdOf("promotions", targetId)
    : targetId;
  if (!isValidTargetId(estId)) return { recorded: false };
  return { recorded: await recordEstablishmentStat(estId, field, request.auth?.uid) };
};
