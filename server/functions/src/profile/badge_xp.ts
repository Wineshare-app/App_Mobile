import { isValidTargetId } from "../stats/stats_keys";

/**
 * XP des badges du profil (spec profil v2 §2.2) : dérivée des compteurs de `users/{uid}.userData`, 200 XP = un niveau.
 * Barème linéaire. Ces valeurs et les conditions affichées (fr-FR) changent ensemble.
 */
export const XP_PER_UNIT = { sommelier: 20, explorateur: 40, fideles: 40 } as const;

export type BadgeXp = Record<keyof typeof XP_PER_UNIT, number>;

const count = (v: unknown): number => (typeof v === "number" && Number.isInteger(v) && v > 0 ? v : 0);

export function badgeXpOf(userData: unknown): BadgeXp {
  const d = (userData ?? {}) as Record<string, unknown>;
  return {
    sommelier: count(d.wineCount) * XP_PER_UNIT.sommelier,
    explorateur: count(d.establishmentCount) * XP_PER_UNIT.explorateur,
    fideles: count(d.friendCount) * XP_PER_UNIT.fideles,
  };
}

/** Clé absente = 0 : un compte sans activité ne déclenche aucune écriture. */
export function sameBadgeXp(stored: unknown, computed: BadgeXp): boolean {
  const s = (stored !== null && typeof stored === "object" ? stored : {}) as Record<string, unknown>;
  return (Object.keys(computed) as (keyof BadgeXp)[]).every((k) => (s[k] ?? 0) === computed[k]);
}

/** Post créé → établissement visité par son auteur, ou null (non publié, id invalide). */
export function visitOf(post: unknown): { authorId: string; establishmentId: string } | null {
  const p = (post ?? {}) as Record<string, unknown>;
  if (p.status !== "published" || !isValidTargetId(p.authorId) || !isValidTargetId(p.establishmentId)) return null;
  return { authorId: p.authorId, establishmentId: p.establishmentId };
}
