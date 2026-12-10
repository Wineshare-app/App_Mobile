/** Abonnement Premium pro, payé sur le site par Stripe : règles pures, sans Firebase ni Stripe, testées par `billing.test.ts`. */

export const PLANS = ["founder", "monthly", "annual"] as const;
export type Plan = (typeof PLANS)[number];

export const isPlan = (v: unknown): v is Plan => (PLANS as readonly unknown[]).indexOf(v) !== -1;

const DAY_MS = 86_400_000;
/** Offre Fondateur ouverte jusqu'au 31 décembre 2026 inclus, heure de Paris. */
export const FOUNDER_DEADLINE_MS = Date.parse("2026-12-31T23:59:59+01:00");
export const FOUNDER_PLACES = 30;
export const FOUNDER_PAID_MONTHS = 12;
/** CGV article 5.3 : délai de régularisation après un paiement en échec. */
const GRACE_MS = 7 * DAY_MS;
/** Plus long que la page de paiement (31 minutes) : une place n'est pas libérée pendant qu'on la paie. */
const RESERVATION_MS = 40 * 60_000;

/** Statuts Stripe d'un abonnement encore vivant : en souscrire un second ferait payer deux fois. */
const LIVE = new Set(["trialing", "active", "past_due", "unpaid", "paused"]);

/** Ce que les règles lisent d'un abonnement Stripe. */
export interface SubscriptionView {
  status: string;
  periodStartMs: number;
  periodEndMs: number;
  cancelling: boolean;
  founder: boolean;
  /** Formule choisie au paiement (métadonnée Stripe `plan`). */
  plan?: string;
}

export interface Access {
  premium: boolean;
  premiumUntilMs: number | null;
  willRenew: boolean;
  founder?: true;
  plan?: string;
}

function untilOf(s: SubscriptionView): number | null {
  if (s.status === "trialing" || s.status === "active") return s.periodEndMs;
  if (s.status === "past_due") return s.periodStartMs + GRACE_MS;
  return null;
}

/** L'accès que donnent TOUS les abonnements d'un compte : le plus lointain l'emporte. */
export function accessOf(subscriptions: SubscriptionView[], nowMs: number): Access {
  let best: { until: number; s: SubscriptionView } | null = null;
  for (const s of subscriptions) {
    const until = untilOf(s);
    if (until != null && until > nowMs && (best == null || until > best.until)) best = { until, s };
  }
  if (best == null) return { premium: false, premiumUntilMs: null, willRenew: false };
  return { premium: true, premiumUntilMs: best.until, willRenew: !best.s.cancelling, ...(best.s.founder ? { founder: true as const } : {}), ...(best.s.plan ? { plan: best.s.plan } : {}) };
}

/** Jours d'essai offerts, ou null : un seul essai par compte. */
export function trialDaysFor(plan: Plan, hadSubscription: boolean): number | null {
  if (hadSubscription) return null;
  return plan === "founder" ? 90 : 30;
}

/** Motif de refus d'ouvrir le paiement, ou null. Le nombre de places Fondateur se vérifie à part (`reserveFounder`). */
export function checkoutRefusal({ plan, kybStatus, statuses, nowMs }: { plan: Plan; kybStatus: unknown; statuses: string[]; nowMs: number }): string | null {
  if (kybStatus !== "APPROVED") return "Votre dossier professionnel doit être validé avant de vous abonner.";
  if (statuses.some((s) => LIVE.has(s))) return "Vous avez déjà un abonnement : gérez-le depuis « Gérer mon abonnement ».";
  if (plan !== "founder") return null;
  if (nowMs > FOUNDER_DEADLINE_MS) return "L'offre Fondateur est terminée.";
  if (statuses.some((s) => s !== "incomplete_expired")) return "L'offre Fondateur est réservée aux nouveaux abonnés.";
  return null;
}

/** Places Fondateur par uid : 0 = confirmée (à vie), sinon fin de la réservation. Rend les places à écrire, ou null si c'est complet. */
export function reserveFounder(holders: Record<string, number>, uid: string, nowMs: number): Record<string, number> | null {
  const kept: Record<string, number> = {};
  for (const id of Object.keys(holders)) {
    if (holders[id] === 0 || holders[id] > nowMs) kept[id] = holders[id];
  }
  if (kept[uid] === 0) return kept;
  if (!(uid in kept) && Object.keys(kept).length >= FOUNDER_PLACES) return null;
  return { ...kept, [uid]: nowMs + RESERVATION_MS };
}

export const mustMoveToStandard = (onFounderPrice: boolean, paidInvoices: number): boolean => onFounderPrice && paidInvoices >= FOUNDER_PAID_MONTHS;
