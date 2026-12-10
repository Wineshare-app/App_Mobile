/**
 * Abonnement Premium pro (spec Premium, « Contrat serveur ») — logique pure, sans Firebase, testée par `premium.test.ts`.
 * Un évènement RevenueCat y devient l'état d'abonnement de chaque compte concerné ; `store.ts` l'écrit.
 */

const ENTITLEMENT = "premium";

/**
 * Convention de nommage des produits de la formule Fondateur (50 premiers établissements, badge « Établissement fondateur » à vie) :
 * tout `product_id` qui COMMENCE par ce préfixe en fait partie. Le préfixe couvre le Test Store et l'App Store (`wineshare_fondateur`)
 * comme le format Google Play « productId:basePlanId » (`wineshare_fondateur:base`). Les produits Standard sont
 * `wineshare_standard` et `wineshare_annual`.
 */
const FOUNDER_PRODUCT_PREFIX = "wineshare_fondateur";

/** Évènements qui ouvrent l'accès jusqu'à `expiration_at_ms`. */
const GRANTS = new Set(["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "SUBSCRIPTION_EXTENDED", "TEMPORARY_ENTITLEMENT_GRANT"]);

/** Champs de l'évènement RevenueCat que le serveur lit (`body.event`). */
export interface RevenueCatEvent {
  id: string;
  type: string;
  event_timestamp_ms: number;
  app_user_id?: unknown;
  entitlement_ids?: unknown;
  expiration_at_ms?: unknown;
  environment?: unknown;
  store?: unknown;
  transferred_from?: unknown;
  transferred_to?: unknown;
  product_id?: unknown;
}

/** État d'abonnement d'un compte ; `lastEventMs`/`lastEventId` servent à l'ordre et à l'idempotence. */
export interface Subscription {
  premium: boolean;
  premiumUntilMs: number | null;
  willRenew: boolean;
  store: string | null;
  environment: string | null;
  lastEventMs: number;
  lastEventId: string;
  /** Badge « Établissement fondateur », à vie : posé par un octroi de la formule Fondateur, jamais remis à false (absent = inchangé). */
  founder?: true;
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

const isNumber = (v: unknown): v is number => typeof v === "number" && Number.isFinite(v);
const text = (v: unknown): string | null => (typeof v === "string" && v !== "" ? v : null);

/** L'évènement de la charge utile `{ event: {...} }`, ou null s'il n'est pas identifiable et daté. */
export function parseEvent(body: unknown): RevenueCatEvent | null {
  const event = (body as { event?: unknown } | null | undefined)?.event;
  if (typeof event !== "object" || event === null || Array.isArray(event)) return null;
  const e = event as Record<string, unknown>;
  return text(e.id) != null && text(e.type) != null && isNumber(e.event_timestamp_ms) ? (e as unknown as RevenueCatEvent) : null;
}

/** uid Firebase plausible : écarte les identifiants anonymes de RevenueCat (`$RCAnonymousID:…`), les chemins et les ids vides ou trop longs. */
const isUid = (v: unknown): v is string => typeof v === "string" && /^[A-Za-z0-9_-]{1,128}$/.test(v);

const uidsOf = (v: unknown): string[] => (Array.isArray(v) ? [...new Set(v.filter(isUid))] : []);

const hasPremium = (e: RevenueCatEvent): boolean => Array.isArray(e.entitlement_ids) && e.entitlement_ids.includes(ENTITLEMENT);

/** Évènement du bac à sable ou du Test Store : jamais de la production, même si RevenueCat le déclare `PRODUCTION`. */
const isSandbox = (e: RevenueCatEvent): boolean => String(e.environment).toUpperCase() === "SANDBOX" || String(e.store).toUpperCase() === "TEST_STORE";

/** Un évènement SANDBOX ou TEST_STORE n'est traité que si `revenuecat.acceptSandbox` vaut true dans `app_config/metadata`. */
export const shouldProcess = (e: RevenueCatEvent, acceptSandbox: boolean): boolean => acceptSandbox || !isSandbox(e);

/** Mises à jour imposées par un évènement (une par compte) et motifs des accès refusés, à journaliser. */
export interface Decision {
  updates: Update[];
  refused: string[];
}

const nothing: Decision = { updates: [], refused: [] };

const isFounderProduct = (productId: unknown): boolean => typeof productId === "string" && productId.startsWith(FOUNDER_PRODUCT_PREFIX);

/** Le champ `founder` à écrire : `{ founder: true }` seulement si `founder === true`, sinon rien. JAMAIS false : le badge est à vie. */
export const founderField = (founder: unknown): { founder?: true } => (founder === true ? { founder: true } : {});

const futureMs = (ms: unknown, nowMs: number): number | null => (isNumber(ms) && ms > nowMs ? ms : null);
const baseOf = (e: RevenueCatEvent) => ({ store: text(e.store), environment: text(e.environment), lastEventMs: e.event_timestamp_ms, lastEventId: e.id });
const noAccess = (e: RevenueCatEvent): Subscription => ({ ...baseOf(e), premium: false, premiumUntilMs: null, willRenew: false });
const access = (e: RevenueCatEvent, premiumUntilMs: number, willRenew: boolean): Subscription => ({ ...baseOf(e), premium: true, premiumUntilMs, willRenew });

/**
 * Ce qu'impose un évènement hors transfert (celui-ci : `decideTransfer`). Vide pour un évènement sans effet : autre
 * entitlement, `TEST`, `BILLING_ISSUE`, `SUBSCRIPTION_PAUSED` (état inchangé) et types inconnus. Échec fermé : l'accès
 * n'est jamais ouvert sans une expiration future (après `nowMs`) ; une résiliation qui n'en a plus retire l'accès.
 */
export function decide(e: RevenueCatEvent, nowMs: number): Decision {
  if (!hasPremium(e)) return nothing;
  const until = futureMs(e.expiration_at_ms, nowMs);
  const one = (sub: Subscription): Update[] => (isUid(e.app_user_id) ? [{ uid: e.app_user_id, sub }] : []);

  if (GRANTS.has(e.type)) {
    return until == null ? { updates: [], refused: [`${e.type} sans expiration future valide : Premium non accordé`] } : { updates: one({ ...access(e, until, true), ...founderField(isFounderProduct(e.product_id)) }), refused: [] };
  }
  if (e.type === "CANCELLATION") return { updates: one(until == null ? noAccess(e) : access(e, until, false)), refused: [] };
  if (e.type === "EXPIRATION") return { updates: one(noAccess(e)), refused: [] };
  return nothing;
}

/** Les comptes qu'un transfert met en jeu (sources et bénéficiaires utilisables) : tous lus dans la même transaction. */
export const transferAccountsOf = (e: RevenueCatEvent): string[] => (e.type === "TRANSFER" && hasPremium(e) ? [...new Set([...uidsOf(e.transferred_from), ...uidsOf(e.transferred_to)])] : []);

/** Ce que la transaction d'un transfert a lu d'un compte : son dernier évènement et, s'il est encore Premium, son `premiumUntil`. */
export interface AccountState {
  last: LastEvent | null;
  premiumUntilMs: number | null;
}

/**
 * Transfert, décidé sur des états lus dans la MÊME transaction que les écritures : les sources perdent l'accès, les
 * bénéficiaires reçoivent la durée restante la plus longue des sources RÉELLEMENT révoquées par cet évènement (ni plus
 * ancien que leur dernier évènement, ni déjà traité) qui étaient encore Premium avec un `premiumUntil` futur, sans
 * renouvellement. Sinon personne ne gagne : un abonnement qui change de titulaire ne doit jamais rester ouvert aux deux.
 */
export function decideTransfer(e: RevenueCatEvent, nowMs: number, states: ReadonlyMap<string, AccountState>): Decision {
  if (!hasPremium(e)) return nothing;
  const to = uidsOf(e.transferred_to);
  const from = uidsOf(e.transferred_from).filter((uid) => !to.includes(uid));
  const lost = noAccess(e);
  const updates: Update[] = [];
  const refused: string[] = [];
  const ends: number[] = [];
  for (const uid of from) {
    const state = states.get(uid);
    if (isStale(state?.last ?? null, lost)) {
      refused.push(`TRANSFER : source ${uid} non révoquée (évènement déjà traité ou plus ancien que son dernier)`);
      continue;
    }
    updates.push({ uid, sub: lost });
    const end = futureMs(state?.premiumUntilMs, nowMs);
    if (end != null) ends.push(end);
  }
  if (to.length === 0) return { updates, refused };
  if (ends.length === 0) return { updates, refused: [...refused, "TRANSFER : aucune source révoquée par cet évènement et encore Premium : Premium non accordé"] };
  const gained = access(e, Math.max(...ends), false);
  for (const uid of to) {
    if (isStale(states.get(uid)?.last ?? null, gained)) refused.push(`TRANSFER : bénéficiaire ${uid} non crédité (évènement déjà traité ou plus ancien que son dernier)`);
    else updates.push({ uid, sub: gained });
  }
  return { updates, refused };
}

/**
 * Ce que reçoit une fiche créée APRÈS l'achat de son propriétaire : la fin d'accès de l'abonnement, seulement si le compte est
 * Premium avec une fin FUTURE (échec fermé, comme `decide`) ; `null` = rien à recopier. Le webhook ne recopie l'abonnement que
 * sur les fiches qui existent au moment de l'évènement ; sans cette règle, une fiche créée ensuite resterait non Premium
 * jusqu'au prochain renouvellement.
 */
export const inheritedUntil = (premium: unknown, premiumUntilMs: unknown, nowMs: number): number | null => (premium === true ? futureMs(premiumUntilMs, nowMs) : null);

/** Évènement déjà traité (même `id`) ou plus ancien que le dernier traité : sans effet. */
export function isStale(last: LastEvent | null, sub: Subscription): boolean {
  return last != null && (sub.lastEventId === last.lastEventId || sub.lastEventMs < last.lastEventMs);
}
