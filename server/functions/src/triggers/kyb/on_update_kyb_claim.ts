import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, type LegacyEventContext, logger } from "../../runtime/firebase";
import { claimToProcess, processClaim } from "../../claim/claim";
import { attachEstablishment, recordClaimResult } from "../../claim/store";

/**
 * kyb/{uid} modifié → si un administrateur vient de le valider (APPROVED) et qu'il porte une demande « Récupérer mon établissement »
 * (`claimEstablishmentId`), la fiche est rattachée au pro. Une fiche prise entre-temps n'est pas écrasée : `claimResult` vaut alors
 * `ALREADY_OWNED` et l'app le dit au pro. Rejouable sans effet : une fiche déjà à ce pro reste rattachée.
 */
export default async (change: LegacyDocumentChange<firestore.DocumentSnapshot>, context: LegacyEventContext) => {
  const establishmentId = claimToProcess(change.before.data(), change.after.data());
  if (establishmentId == null) return;
  const uid = context.params.uid;
  try {
    const result = await processClaim({ attach: attachEstablishment, recordResult: recordClaimResult }, uid, establishmentId);
    logger.info(`[claim] fiche ${establishmentId} : ${result}`, { uid });
  } catch (e) {
    logger.error("[Error] onUpdateKybClaim: ", e);
    throw e;
  }
};
