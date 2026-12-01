import { isValidTargetId } from "../stats/stats_keys";

/**
 * Points VIP gagnés par action. Valeurs des maquettes (p-057 : parrainage et dégustation ; p-069 / p-070 : jalons) —
 * le CDC dit seulement « valeurs respectives (x le nombre d'actions) », sans montant ni seuil.
 * `glasses` compte les vins distincts (`wineCount`). Plafonds : `tasting.maxPerDay` dégustations récompensées par jour et par
 * compte (jour de Paris), `referral.max` filleuls récompensés par parrain pour toute sa vie, soit au plus +100 points par jour
 * pour les dégustations et +2000 pour les filleuls. Au-delà, le post ou le filleul compte toujours (compteurs, badges) mais ne
 * rapporte plus de points.
 */
export const REWARDS = {
  establishments: { threshold: 10, points: 50 },
  glasses: { threshold: 25, points: 100 },
  referral: { points: 100, max: 20 },
  tasting: { points: 10, maxPerDay: 10 },
} as const;

export type RewardKind = "establishments" | "glasses" | "referral" | "tasting";

/** Une récompense à accorder. `id` est déterministe : c'est lui qui rend chaque crédit unique par événement source. */
export interface RewardSpec {
  id: string;
  kind: RewardKind;
  points: number;
  /** Seuil franchi, repris dans le texte de la modale (« 10 établissements »). */
  count?: number;
  /** Le client affiche la modale de félicitations (seuls les jalons en ont une, p-069 / p-070). */
  modal: boolean;
}

/** Le compteur qui borne un crédit : `counterId` dans `users/{uid}/rewardCounters`, `max` crédits au plus. */
export interface RewardCap {
  counterId: string;
  max: number;
}

/** Le jour calendaire en France (« AAAA-MM-JJ ») : la limite journalière se renouvelle à minuit, heure de Paris. */
export function parisDay(now: Date): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Paris", year: "numeric", month: "2-digit", day: "2-digit" }).format(now);
}

/**
 * Le plafond d'un crédit, ou `undefined` : une dégustation est bornée par jour (un compteur par jour), un filleul pour toute
 * la vie du parrain ; un jalon n'a pas besoin de plafond (une seule fois par nature, id déterministe).
 */
export function capOf(reward: RewardSpec, now: Date): RewardCap | undefined {
  if (reward.kind === "tasting") return { counterId: `tasting-${parisDay(now)}`, max: REWARDS.tasting.maxPerDay };
  if (reward.kind === "referral") return { counterId: "referral", max: REWARDS.referral.max };
  return undefined;
}

const asCount = (v: unknown): number => (typeof v === "number" && Number.isInteger(v) && v > 0 ? v : 0);
const userData = (v: unknown): Record<string, unknown> => (v !== null && typeof v === "object" ? (v as Record<string, unknown>) : {});

/** Compteurs de `users/{uid}.userData` avant / après une écriture → jalons franchis (une seule fois, à la montée). */
export function milestoneRewards(before: unknown, after: unknown): RewardSpec[] {
  const b = userData(before);
  const a = userData(after);
  const crossed = (field: string, threshold: number): boolean => asCount(b[field]) < threshold && asCount(a[field]) >= threshold;
  const out: RewardSpec[] = [];
  if (crossed("establishmentCount", REWARDS.establishments.threshold)) {
    out.push({ id: `establishments-${REWARDS.establishments.threshold}`, kind: "establishments", points: REWARDS.establishments.points, count: REWARDS.establishments.threshold, modal: true });
  }
  if (crossed("wineCount", REWARDS.glasses.threshold)) {
    out.push({ id: `glasses-${REWARDS.glasses.threshold}`, kind: "glasses", points: REWARDS.glasses.points, count: REWARDS.glasses.threshold, modal: true });
  }
  return out;
}

/** Code de parrainage posé pour la première fois sur le compte du filleul, ou null. Le changer ensuite ne recrédite pas. */
export function newReferredByCode(before: unknown, after: unknown): string | null {
  const had = userData(before).referredByCode;
  const now = userData(after).referredByCode;
  if (typeof had === "string" && had !== "") return null;
  return isValidTargetId(now) ? now : null;
}

/** Crédit du parrain : un seul par filleul, quel que soit le nombre de fois où le code est reposé. */
export function referralRewardOf(referredUid: string): RewardSpec {
  return { id: `referral-${referredUid}`, kind: "referral", points: REWARDS.referral.points, modal: false };
}

/** Post publié → crédit de son auteur, un seul par post ; null si non publié ou ids invalides. */
export function tastingRewardOf(postId: string, post: unknown): { authorId: string; reward: RewardSpec } | null {
  const p = (post ?? {}) as Record<string, unknown>;
  if (p.status !== "published" || !isValidTargetId(p.authorId) || !isValidTargetId(postId)) return null;
  return { authorId: p.authorId, reward: { id: `tasting-${postId}`, kind: "tasting", points: REWARDS.tasting.points, modal: false } };
}
