import * as crypto from "crypto";
import * as zlib from "zlib";

/**
 * Téléchargements des applications sur les boutiques — logique pure (aucun appel réseau ni Firebase), testée par
 * `store_downloads.test.ts`. La lecture des boutiques est dans `triggers/stats/sync_store_downloads.ts`.
 */

export type AppKey = "client" | "pro";
export type Counts = Record<AppKey, number>;

export const PLAY_PACKAGES: Record<AppKey, string> = { client: "com.wineshare.client", pro: "com.wineshare.pro" };
/** « Apple Identifier » des deux applications (identifiants numériques de leurs pages App Store). */
export const APPLE_IDS: Record<string, AppKey> = { "6834322521": "client", "6834322392": "pro" };
/** Premiers téléchargements : 1 (iPhone/iPad), 1F (universelle), 1T (iPad), F1 (Mac Catalyst). Les re-téléchargements (3F…) et mises à jour (7…) n'en font pas partie. */
const FIRST_DOWNLOAD_TYPES = new Set(["1", "1F", "1T", "F1"]);

export const zero = (): Counts => ({ client: 0, pro: 0 });

/** Chemin, dans le bucket des rapports Google Play, des installations d'une application pour un mois (`YYYYMM`). */
export const playInstallsPath = (pkg: string, month: string): string => `stats/installs/installs_${pkg}_${month}_overview.csv`;

/** Mois `YYYYMM` de `from` (`YYYY-MM-DD`) à `to` inclus. */
export function monthsBetween(from: string, to: string): string[] {
  const out: string[] = [];
  let y = Number(from.slice(0, 4));
  let m = Number(from.slice(5, 7));
  const end = Number(to.slice(0, 4)) * 12 + Number(to.slice(5, 7));
  while (y * 12 + m <= end) {
    out.push(`${y}${String(m).padStart(2, "0")}`);
    m += 1;
    if (m > 12) { m = 1; y += 1; }
  }
  return out;
}

/** Jours `YYYY-MM-DD` de `from` à `to` inclus (UTC). */
export function daysBetween(from: string, to: string): string[] {
  const out: string[] = [];
  for (let t = Date.parse(`${from}T00:00:00Z`); t <= Date.parse(`${to}T00:00:00Z`); t += 86_400_000) out.push(new Date(t).toISOString().slice(0, 10));
  return out;
}

/** Texte d'un export Google Play : UTF-16 avec BOM le plus souvent, UTF-8 sinon. */
export function decodePlayCsv(buf: Buffer): string {
  if (buf.length >= 2 && buf[0] === 0xff && buf[1] === 0xfe) return buf.subarray(2).toString("utf16le");
  if (buf.length >= 3 && buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf) return buf.subarray(3).toString("utf8");
  return buf.toString("utf8");
}

/** Découpe une ligne CSV (guillemets doubles et virgules dans les champs pris en charge). */
function csvLine(line: string): string[] {
  const out: string[] = [];
  let cur = "";
  let quoted = false;
  for (let i = 0; i < line.length; i++) {
    const c = line[i];
    if (quoted) {
      if (c === '"' && line[i + 1] === '"') { cur += '"'; i++; } else if (c === '"') quoted = false; else cur += c;
    } else if (c === '"') quoted = true;
    else if (c === ",") { out.push(cur); cur = ""; } else cur += c;
  }
  out.push(cur);
  return out;
}

/**
 * Somme de « Daily User Installs » d'un export `installs_<package>_<mois>_overview.csv`. Colonne absente : erreur (le format
 * a changé, mieux vaut le savoir que d'afficher un zéro). Lignes vides ou non numériques ignorées.
 */
export function sumPlayInstalls(csv: string): number {
  const lines = csv.split(/\r?\n/).filter((l) => l.trim() !== "");
  if (lines.length === 0) return 0;
  const col = csvLine(lines[0]).map((h) => h.trim()).indexOf("Daily User Installs");
  if (col < 0) throw new Error("colonne « Daily User Installs » absente de l'export Google Play");
  let total = 0;
  for (const line of lines.slice(1)) {
    const n = Number(csvLine(line)[col]);
    if (Number.isFinite(n) && n > 0) total += n;
  }
  return total;
}

/** « Daily User Installs » de chaque jour (`YYYY-MM-DD`) d'un export Google Play ; mêmes erreurs que `sumPlayInstalls`. */
export function playDailyInstalls(csv: string): Record<string, number> {
  const lines = csv.split(/\r?\n/).filter((l) => l.trim() !== "");
  const out: Record<string, number> = {};
  if (lines.length === 0) return out;
  const head = csvLine(lines[0]).map((h) => h.trim());
  const col = head.indexOf("Daily User Installs");
  const dateCol = head.indexOf("Date");
  if (col < 0 || dateCol < 0) throw new Error("colonnes « Date » et « Daily User Installs » absentes de l'export Google Play");
  for (const line of lines.slice(1)) {
    const cells = csvLine(line);
    const day = (cells[dateCol] ?? "").trim();
    const n = Number(cells[col]);
    if (/^\d{4}-\d{2}-\d{2}$/.test(day) && Number.isFinite(n) && n > 0) out[day] = (out[day] ?? 0) + n;
  }
  return out;
}

/** Premiers téléchargements par application dans un rapport de ventes App Store (TSV décompressé). */
export function sumSalesDownloads(tsv: string): Counts {
  const lines = tsv.split(/\r?\n/).filter((l) => l.trim() !== "");
  const counts = zero();
  if (lines.length === 0) return counts;
  const header = lines[0].split("\t").map((h) => h.trim());
  const type = header.indexOf("Product Type Identifier");
  const units = header.indexOf("Units");
  const apple = header.indexOf("Apple Identifier");
  if (type < 0 || units < 0 || apple < 0) throw new Error("colonnes du rapport de ventes App Store introuvables");
  for (const line of lines.slice(1)) {
    const cells = line.split("\t");
    const app = APPLE_IDS[(cells[apple] ?? "").trim()];
    const n = Number(cells[units]);
    if (app && FIRST_DOWNLOAD_TYPES.has((cells[type] ?? "").trim()) && Number.isFinite(n) && n > 0) counts[app] += n;
  }
  return counts;
}

/** Rapport de ventes téléchargé : gzip, ou déjà en clair. */
export function gunzipIfNeeded(buf: Buffer): string {
  return (buf.length > 2 && buf[0] === 0x1f && buf[1] === 0x8b ? zlib.gunzipSync(Uint8Array.from(buf)) : buf).toString("utf8");
}

/** Clé privée .p8 collée dans un secret : retours à la ligne parfois saisis sous la forme `\n`. */
export const normalizePem = (key: string): string => key.trim().replace(/\\n/g, "\n");

/** Jeton JWT ES256 de l'API App Store Connect (validité 10 minutes, 20 au plus). */
export function appStoreToken(keyId: string, issuerId: string, privateKey: string, nowSeconds: number): string {
  const b64 = (o: object) => Buffer.from(JSON.stringify(o)).toString("base64url");
  const data = `${b64({ alg: "ES256", kid: keyId, typ: "JWT" })}.${b64({ iss: issuerId, iat: nowSeconds, exp: nowSeconds + 600, aud: "appstoreconnect-v1" })}`;
  const sig = crypto.sign("sha256", Uint8Array.from(Buffer.from(data)), { key: normalizePem(privateKey), dsaEncoding: "ieee-p1363" });
  return `${data}.${sig.toString("base64url")}`;
}

export const sumCounts = (list: Counts[]): Counts => list.reduce((a, c) => ({ client: a.client + c.client, pro: a.pro + c.pro }), zero());
