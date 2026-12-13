/** Téléchargements des applications (document `app_stats/downloads`, écrit par la fonction `syncStoreDownloads`). */

export interface AppCounts { client: number; pro: number }
export interface StoreDownloads {
  total?: AppCounts;
  /** Un jour (`YYYY-MM-DD`) -> téléchargements par application. Google Play : `days` ; App Store : `days`. */
  days?: Record<string, AppCounts>;
  error?: string | null;
}
export interface DownloadsDoc { android?: StoreDownloads; ios?: StoreDownloads; updatedAt?: Date }

export interface DayPoint {
  date: string;
  ios: number;
  android: number;
  total: number;
  /** Cumul depuis le premier jour, toutes boutiques. */
  cumulative: number;
  cumulativeIos: number;
  cumulativeAndroid: number;
}

export type AppFilter = "all" | "client" | "pro";

/** Téléchargements d'un jour pour l'application choisie (`all` : les deux). */
const sum = (c: AppCounts | undefined, app: AppFilter = "all") => (c ? (app === "client" ? c.client : app === "pro" ? c.pro : c.client + c.pro) : 0);
const addDays = (day: string, n: number) => new Date(Date.parse(`${day}T00:00:00Z`) + n * 86_400_000).toISOString().slice(0, 10);

/**
 * Une ligne par jour calendaire, du premier jour connu à `last` (jours sans donnée = 0), avec les cumuls. `last` vaut le dernier
 * jour connu des deux boutiques : un jour sans rapport n'est pas distingué d'un jour sans téléchargement.
 */
export function buildSeries(doc: DownloadsDoc | null | undefined, app: AppFilter = "all"): DayPoint[] {
  const iosDays = doc?.ios?.days ?? {};
  const androidDays = doc?.android?.days ?? {};
  const known = [...Object.keys(iosDays), ...Object.keys(androidDays)].sort();
  if (known.length === 0) return [];
  const out: DayPoint[] = [];
  let cumulative = 0, cumulativeIos = 0, cumulativeAndroid = 0;
  for (let day = known[0]; day <= known[known.length - 1]; day = addDays(day, 1)) {
    const ios = sum(iosDays[day], app);
    const android = sum(androidDays[day], app);
    cumulative += ios + android; cumulativeIos += ios; cumulativeAndroid += android;
    out.push({ date: day, ios, android, total: ios + android, cumulative, cumulativeIos, cumulativeAndroid });
  }
  return out;
}

/** Les `n` derniers jours de la série (toute la série si `n` est nul). */
export const lastDays = (series: DayPoint[], n: number): DayPoint[] => (n > 0 ? series.slice(-n) : series);

/** Total des téléchargements de la période et de la période précédente de même longueur, pour la tendance. */
export function periodTotals(series: DayPoint[], n: number): { current: number; previous: number } {
  const tail = series.slice(-n).reduce((a, p) => a + p.total, 0);
  const before = series.slice(-2 * n, -n).reduce((a, p) => a + p.total, 0);
  return { current: tail, previous: before };
}

/** Répartition par application et par boutique, tirée des totaux stockés. */
export function perApp(doc: DownloadsDoc | null | undefined): { client: { ios: number; android: number }; pro: { ios: number; android: number } } {
  return {
    client: { ios: doc?.ios?.total?.client ?? 0, android: doc?.android?.total?.client ?? 0 },
    pro: { ios: doc?.ios?.total?.pro ?? 0, android: doc?.android?.total?.pro ?? 0 },
  };
}
