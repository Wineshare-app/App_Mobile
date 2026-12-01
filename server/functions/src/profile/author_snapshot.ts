/**
 * Identité de l'auteur recopiée à l'écriture dans `posts/{id}.author` et `posts/{id}/commentary/{id}.sender`
 * (PostAuthor de commun). Seuls ces trois champs suivent `users/{uid}` ; `id` et `badge` ne sont jamais réécrits.
 */
export interface AuthorIdentity {
  firstname: string;
  lastname: string;
  userProfileImage: { url: string | null; compressedUrl: string | null } | null;
}

const str = (v: unknown): string | null => (typeof v === "string" ? v : null);

/** Normalisé comme l'écrit le client (`firstname ?? ''`) : absent et vide ne font pas un changement. */
function identityOf(doc: Record<string, unknown>): AuthorIdentity {
  const img = (doc.userProfileImage ?? {}) as Record<string, unknown>;
  const url = str(img.url);
  const compressedUrl = str(img.compressedUrl);
  return {
    firstname: str(doc.firstname) ?? "",
    lastname: str(doc.lastname) ?? "",
    userProfileImage: url == null && compressedUrl == null ? null : { url, compressedUrl },
  };
}

/**
 * Identité à recopier quand `after` (users/{uid}) diffère de `before`, sinon null. Aucune lecture : tout vient
 * de l'évènement. Créé ou supprimé → null (aucun post encore / rien à recopier). Seul un compte `client`
 * propage : les réponses du pro sont signées du nom et du logo de la fiche, pas de son compte.
 * Le rattrapage (tool/backfill_authors.mjs) passe en `before` la copie stockée dans le post ou le commentaire.
 */
export function identityToPropagate(before: unknown, after: unknown): AuthorIdentity | null {
  if (before == null || after == null) return null;
  const a = after as Record<string, unknown>;
  if (a.userType !== "client") return null;
  const next = identityOf(a);
  return JSON.stringify(identityOf(before as Record<string, unknown>)) === JSON.stringify(next) ? null : next;
}

/** Écriture ciblée (`update`) des seuls champs recopiés sous `author.` ou `sender.`. */
export function copyFields(prefix: "author" | "sender", identity: AuthorIdentity): Record<string, unknown> {
  return {
    [`${prefix}.firstname`]: identity.firstname,
    [`${prefix}.lastname`]: identity.lastname,
    [`${prefix}.userProfileImage`]: identity.userProfileImage,
  };
}
