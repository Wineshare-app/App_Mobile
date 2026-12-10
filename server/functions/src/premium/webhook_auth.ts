import { createHash, timingSafeEqual } from "node:crypto";

const digest = (v: string) => new Uint8Array(createHash("sha256").update(v, "utf8").digest());

/**
 * L'en-tête `Authorization` est le secret du webhook. Comparaison à temps constant (empreintes de même longueur) ;
 * sans secret configuré, rien ne passe — pas même un en-tête vide. Le secret est rogné : `echo x | secrets:set` y laisse un saut de ligne.
 */
export function isAuthorized(header: unknown, secret: string | undefined): boolean {
  const expected = secret?.trim() ?? "";
  if (expected === "" || typeof header !== "string") return false;
  return timingSafeEqual(digest(header), digest(expected));
}
