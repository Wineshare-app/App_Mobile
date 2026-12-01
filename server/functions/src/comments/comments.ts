/**
 * Suppression d'un commentaire — logique pure (qui est nettoyé, borne du compteur), sans Firebase, testée par
 * `comments.test.ts`. `store.ts` l'applique à Firestore.
 */

import { routeOf } from "../notifications/notifications";

const nonEmpty = (v: unknown): string | undefined => (typeof v === "string" && v !== "" ? v : undefined);

/** `replyCount` du post après la suppression d'un commentaire : -1, jamais sous 0 ; compteur absent ou illisible : 0. */
export function replyCountAfterDelete(current: unknown): number {
  return typeof current === "number" && Number.isFinite(current) ? Math.max(0, current - 1) : 0;
}

/**
 * L'id du commentaire auquel répondait le commentaire supprimé (`metadata.replyTo.commentId`), sinon undefined.
 * Le client écrit `metadata` librement : tout ce qui n'est pas un identifiant simple (un « / » en fait un chemin Firestore
 * invalide, donc une erreur rejouée à chaque livraison) est ignoré, comme `routeOf` le fait pour les routes.
 */
export function replyToOf(data: unknown): string | undefined {
  const id = nonEmpty((data as { metadata?: { replyTo?: { commentId?: unknown } | null } | null } | null | undefined)?.metadata?.replyTo?.commentId);
  return id !== undefined && /^[A-Za-z0-9_-]{1,128}$/.test(id) ? id : undefined;
}

/**
 * L'entrée `comment-{id}` d'une boîte est-elle bien celle de ce commentaire ? L'id d'un commentaire est choisi par son
 * auteur : un id repris d'un commentaire d'une autre publication ferait retirer l'entrée d'un tiers. La route désigne la
 * publication, `actorId` l'auteur du commentaire (voir `commentNotifs`).
 */
export function isCommentEntry(entry: unknown, postId: string, senderId: unknown): boolean {
  const e = entry as { route?: unknown; actorId?: unknown } | null | undefined;
  return typeof senderId === "string" && e?.route === routeOf("post", postId) && e?.actorId === senderId;
}

/**
 * Les comptes dont la boîte porte l'entrée du commentaire : l'auteur du post (`comment`) et l'auteur du commentaire
 * parent (`reply`), comme `commentNotifs` les désigne, sans doublon. Sans filtre sur l'auteur du commentaire : s'il est
 * l'un des deux, il n'a reçu aucune entrée et retirer un document absent est sans effet. Un id absent ou vide n'est
 * pas un destinataire.
 */
export function notifiedUsers(p: { postAuthorId: unknown; parentAuthorId: unknown }): string[] {
  return [...new Set([p.postAuthorId, p.parentAuthorId].map(nonEmpty).filter((id): id is string => id !== undefined))];
}
