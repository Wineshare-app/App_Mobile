/**
 * Abonnement Premium pro — état écrit sur le compte et ses fiches, logique pure sans Firebase, testée par `premium.test.ts`.
 * Les règles de l'abonnement Stripe sont dans `billing/billing.ts` ; `store.ts` écrit le résultat.
 */

/** État d'abonnement d'un compte ; `lastEventMs`/`lastEventId` servent à l'ordre et à l'idempotence. */
export interface Subscription {
  premium: boolean;
  premiumUntilMs: number | null;
  willRenew: boolean;
  store: string | null;
  environment: string | null;
  lastEventMs: number;
  lastEventId: string;
  /** Badge « Établissement fondateur », à vie : posé par un abonnement Fondateur, jamais remis à false (absent = inchangé). */
  founder?: true;
  /** Formule Stripe en cours, affichée par la page Abonnement du site. */
  plan?: string;
}

export interface Update {
  uid: string;
  sub: Subscription;
}

/** Dernier évènement traité pour un compte, tel que relu dans son document d'abonnement. */
export interface LastEvent {
  lastEventMs: number;
  lastEventId: string;
}

/** Le champ `founder` à écrire : `{ founder: true }` seulement si `founder === true`, sinon rien. JAMAIS false : le badge est à vie. */
export const founderField = (founder: unknown): { founder?: true } => (founder === true ? { founder: true } : {});

/**
 * Ce que reçoit une fiche créée APRÈS l'achat de son propriétaire : la fin d'accès de l'abonnement, seulement si le compte est
 * Premium avec une fin FUTURE (échec fermé) ; `null` = rien à recopier.
 */
export const inheritedUntil = (premium: unknown, premiumUntilMs: unknown, nowMs: number): number | null =>
  premium === true && typeof premiumUntilMs === "number" && Number.isFinite(premiumUntilMs) && premiumUntilMs > nowMs ? premiumUntilMs : null;

/** Évènement déjà traité (même `id`) ou plus ancien que le dernier traité : sans effet. */
export function isStale(last: LastEvent | null, sub: Subscription): boolean {
  return last != null && (sub.lastEventId === last.lastEventId || sub.lastEventMs < last.lastEventMs);
}
