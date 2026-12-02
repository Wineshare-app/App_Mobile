/**
 * « Récupérer mon établissement » : le pro désigne une fiche sans propriétaire dans son dossier KYB (`claimEstablishmentId`). Rien n'est
 * rattaché à la demande ; la fiche l'est quand un administrateur valide le dossier (`kybStatus` passe à APPROVED). Toute la décision vit
 * ici, sans Firebase, pour être testée ; le déclencheur (triggers/kyb) apporte les lectures et écritures.
 */

export type ClaimResult = "ATTACHED" | "ALREADY_OWNED" | "NOT_FOUND";

export interface ClaimDeps {
  /** Rattache la fiche à `uid` dans une transaction qui relit son propriétaire. Rejouable : une fiche déjà à `uid` donne `ATTACHED`. */
  attach(uid: string, establishmentId: string): Promise<ClaimResult>;
  /** Écrit `claimResult` sur le dossier du pro (lu par l'app pour afficher un refus). */
  recordResult(uid: string, result: ClaimResult): Promise<void>;
}

const APPROVED = "APPROVED";

/** Identifiant utilisable tel quel dans `doc()` : un « / » changerait de chemin. */
const isDocId = (id: unknown): id is string => typeof id === "string" && id.length > 0 && id.length <= 128 && !id.includes("/");

/**
 * La fiche à rattacher si ce changement est la validation d'un dossier portant une demande, sinon `null`. Seul le passage à APPROVED
 * compte : les autres écritures du dossier (dont celle de `claimResult`, faite par ce même déclencheur) ne rejouent rien.
 */
export function claimToProcess(before: Record<string, unknown> | undefined, after: Record<string, unknown> | undefined): string | null {
  if (after?.kybStatus !== APPROVED || before?.kybStatus === APPROVED) return null;
  return isDocId(after.claimEstablishmentId) ? after.claimEstablishmentId : null;
}

/** Rattache la fiche demandée et note le résultat sur le dossier. */
export async function processClaim(deps: ClaimDeps, uid: string, establishmentId: string): Promise<ClaimResult> {
  const result = await deps.attach(uid, establishmentId);
  await deps.recordResult(uid, result);
  return result;
}
