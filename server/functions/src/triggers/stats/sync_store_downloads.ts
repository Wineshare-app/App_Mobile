import { firestore } from "firebase-admin";
import { getStorage } from "firebase-admin/storage";
import { logger } from "../../runtime/firebase";
import { ASC_ISSUER_ID, ASC_KEY_ID, ASC_PRIVATE_KEY, ASC_VENDOR_NUMBER, PLAY_REPORTS_BUCKET, STORES_STATS_START, readSecret } from "../../config/secrets";
import {
  appStoreToken, Counts, daysBetween, decodePlayCsv, gunzipIfNeeded, monthsBetween, PLAY_PACKAGES, playDailyInstalls, playInstallsPath, sumCounts,
  sumSalesDownloads, zero, type AppKey,
} from "../../stats/store_downloads";

/**
 * Fonction planifiée (chaque jour) : nombre de téléchargements des deux applications sur Google Play et l'App Store, écrit dans
 * `app_stats/downloads` (lu par le tableau de bord du back-office, administrateurs seulement). Chaque boutique est indépendante :
 * une boutique non configurée ou en erreur laisse l'autre à jour et son message d'erreur est affiché dans le back-office.
 *
 * - Google Play : exports d'installations du bucket des rapports (« Daily User Installs » de chaque jour depuis le premier mois). Le
 *   compte de service des fonctions doit avoir le droit de lecture sur ce bucket (Cloud Storage, Lecteur des objets).
 * - App Store : rapports de ventes quotidiens (premiers téléchargements), un jour à la fois, au plus 45 jours par passage
 *   pour rattraper l'historique ; les jours déjà lus ne sont pas relus.
 */
const MAX_DAYS_PER_RUN = 45;
const ASC_URL = "https://api.appstoreconnect.apple.com/v1/salesReports";

const today = (): string => new Date().toISOString().slice(0, 10);
const shiftDays = (day: string, n: number): string => new Date(Date.parse(`${day}T00:00:00Z`) + n * 86_400_000).toISOString().slice(0, 10);
const message = (e: unknown): string => (e instanceof Error ? e.message : String(e)).slice(0, 300);

async function androidCounts(bucketName: string, start: string, previous: Record<string, Counts>, loaded: string[]): Promise<{ days: Record<string, Counts>; total: Counts; loaded: string[] }> {
  const bucket = getStorage().bucket(bucketName);
  const all = monthsBetween(start, today());
  const days: Record<string, Counts> = { ...previous };
  // Les mois clos ne changent plus : seuls le mois courant, le précédent et ceux jamais lus sont (re)lus.
  const refresh = new Set([...all.slice(-2), ...all.filter((m) => !loaded.includes(m))]);
  for (const month of refresh) {
    const monthDays: Record<string, Counts> = {};
    for (const app of Object.keys(PLAY_PACKAGES) as AppKey[]) {
      const file = bucket.file(playInstallsPath(PLAY_PACKAGES[app], month));
      const [exists] = await file.exists();
      if (!exists) continue; // pas encore d'export pour ce mois : zéro
      const [buf] = await file.download();
      for (const [day, n] of Object.entries(playDailyInstalls(decodePlayCsv(buf)))) (monthDays[day] ??= zero())[app] = n;
    }
    for (const day of Object.keys(days)) if (day.startsWith(`${month.slice(0, 4)}-${month.slice(4)}`)) delete days[day];
    Object.assign(days, monthDays);
  }
  return { days, total: sumCounts(Object.values(days)), loaded: all };
}

async function salesOfDay(token: string, vendor: string, day: string): Promise<Counts> {
  const params = new URLSearchParams({
    "filter[frequency]": "DAILY", "filter[reportSubType]": "SUMMARY", "filter[reportType]": "SALES",
    "filter[vendorNumber]": vendor, "filter[reportDate]": day, "filter[version]": "1_1",
  });
  const res = await fetch(`${ASC_URL}?${params}`, { headers: { Authorization: `Bearer ${token}`, Accept: "application/a-gzip" }, signal: AbortSignal.timeout(60_000) });
  if (res.status === 404) return zero(); // aucune vente ce jour-là
  if (!res.ok) throw new Error(`App Store Connect : HTTP ${res.status}`);
  return sumSalesDownloads(gunzipIfNeeded(Buffer.from(await res.arrayBuffer())));
}

async function iosCounts(start: string, previous: Record<string, Counts>): Promise<{ days: Record<string, Counts>; total: Counts; through: string; error: string | null }> {
  const vendor = ASC_VENDOR_NUMBER.value().trim();
  if (!vendor) throw new Error("numéro de fournisseur App Store absent (ASC_VENDOR_NUMBER)");
  const token = appStoreToken(readSecret(ASC_KEY_ID), readSecret(ASC_ISSUER_ID), readSecret(ASC_PRIVATE_KEY), Math.floor(Date.now() / 1000));
  // Un rapport quotidien est publié le lendemain dans la journée : on s'arrête à avant-hier.
  const last = shiftDays(today(), -2);
  const days: Record<string, Counts> = { ...previous };
  const missing = daysBetween(start, last).filter((d) => !days[d]).slice(0, MAX_DAYS_PER_RUN);
  let error: string | null = null;
  for (const day of missing) {
    try {
      days[day] = await salesOfDay(token, vendor, day);
    } catch (e) {
      // Les jours déjà lus sont conservés : le prochain passage reprend au jour en échec.
      logger.error(`[Error] syncStoreDownloads (App Store, ${day}) : `, e);
      error = `${day} : ${message(e)}`;
      break;
    }
  }
  return { days, total: sumCounts(Object.values(days)), through: last, error };
}

export default async (): Promise<void> => {
  const ref = firestore().doc("app_stats/downloads");
  const previous = (await ref.get()).data() ?? {};
  const start = STORES_STATS_START.value().trim() || "2026-11-30";
  const update: Record<string, unknown> = { updatedAt: firestore.FieldValue.serverTimestamp() };

  const bucket = PLAY_REPORTS_BUCKET.value().trim();
  if (!bucket) update.android = { error: "non configuré (bucket des rapports Google Play)" };
  else {
    try {
      const { days, total, loaded } = await androidCounts(bucket, start, previous.android?.days ?? {}, previous.android?.loaded ?? []);
      update.android = { days, total, loaded, error: null };
    } catch (e) {
      logger.error("[Error] syncStoreDownloads (Google Play) : ", e);
      update.android = { error: message(e) };
    }
  }

  try {
    const { days, total, through, error } = await iosCounts(start, previous.ios?.days ?? {});
    update.ios = { days, total, through, error };
  } catch (e) {
    logger.error("[Error] syncStoreDownloads (App Store) : ", e);
    update.ios = { error: message(e) };
  }
  await ref.set(update, { merge: true });
};
