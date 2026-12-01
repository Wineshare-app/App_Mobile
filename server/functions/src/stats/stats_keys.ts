/**
 * Statistiques pro (p-109) — logique pure, sans Firebase, testée par `stats_keys.test.ts`.
 * Noms partagés avec l'app client (`lib/util/stats_recorder.dart`) et l'app pro
 * (`lib/util/stats_period.dart`) : ne pas les renommer d'un seul côté.
 */

/** Champs stockés sous establishments/{id}/stats/{d-YYYY-MM-DD | m-YYYY-MM}. */
export type StatField = "profileViews" | "clicks" | "eventViews" | "promoViews" | "likes" | "comments" | "directions";

/** Métriques que l'app client a le droit d'émettre. `likes`/`comments` n'y sont PAS : triggers serveur uniquement. */
const CLIENT_METRICS: Record<string, StatField> = {
  profileView: "profileViews",
  click: "clicks",
  eventView: "eventViews",
  promoView: "promoViews",
  directions: "directions",
};

/** Champ à incrémenter pour une métrique client, `null` si elle est inconnue. `hasOwnProperty` écarte `toString`, `__proto__`… */
export function fieldForMetric(metric: unknown): StatField | null {
  return typeof metric === "string" && Object.prototype.hasOwnProperty.call(CLIENT_METRICS, metric) ? CLIENT_METRICS[metric] : null;
}

/** Identifiant de document utilisable tel quel dans `collection().doc()` : un '/' changerait de chemin. */
export function isValidTargetId(id: unknown): id is string {
  return typeof id === "string" && id.length > 0 && id.length <= 128 && !id.includes("/");
}

// Les fonctions tournent en UTC : sans fuseau explicite, tout ce qui arrive entre 0 h et 2 h à Paris tomberait la veille.
const PARIS = new Intl.DateTimeFormat("en-CA", { timeZone: "Europe/Paris", year: "numeric", month: "2-digit", day: "2-digit" });

function parisParts(date: Date): { year: string; month: string; day: string } {
  const parts = PARIS.formatToParts(date);
  const get = (type: string): string => parts.find((p) => p.type === type)?.value ?? "";
  return { year: get("year"), month: get("month"), day: get("day") };
}

/** « 2026-09-23 » — jour civil à Paris. */
export function parisDayKey(date: Date): string {
  const { year, month, day } = parisParts(date);
  return `${year}-${month}-${day}`;
}

/** « 2026-09 » — mois civil à Paris. */
export function parisMonthKey(date: Date): string {
  const { year, month } = parisParts(date);
  return `${year}-${month}`;
}
