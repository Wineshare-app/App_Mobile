const PENDING = "PENDING";

/**
 * `true` si ce changement est une soumission de dossier KYB : premier envoi (document créé en PENDING) ou renvoi
 * après refus (REJECTED → PENDING). Les autres écritures (validation, refus, retour de claim) ne redéclenchent rien.
 */
export function kybJustSubmitted(before: Record<string, unknown> | undefined, after: Record<string, unknown> | undefined): boolean {
  return after?.kybStatus === PENDING && before?.kybStatus !== PENDING;
}
