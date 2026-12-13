import { test } from "node:test";
import * as assert from "node:assert/strict";
import * as crypto from "crypto";
import * as zlib from "zlib";
import {
  appStoreToken, daysBetween, decodePlayCsv, gunzipIfNeeded, monthsBetween, playDailyInstalls, playInstallsPath, sumCounts, sumPlayInstalls, sumSalesDownloads, zero,
} from "./store_downloads";

const playCsv = [
  "Date,Package Name,Daily Device Installs,Daily Device Uninstalls,Daily Device Upgrades,Total User Installs,Daily User Installs,Daily User Uninstalls",
  "2026-12-01,com.wineshare.client,5,1,0,40,4,1",
  "2026-12-02,com.wineshare.client,3,0,0,43,3,0",
  "",
].join("\r\n");

test("Google Play : somme de « Daily User Installs » d'un export UTF-16 avec BOM", () => {
  const buf = Buffer.from([0xff, 0xfe, ...Buffer.from(playCsv, "utf16le")]);
  assert.equal(sumPlayInstalls(decodePlayCsv(buf)), 7);
});

test("Google Play : UTF-8 accepté, colonne absente = erreur, export vide = 0", () => {
  assert.equal(sumPlayInstalls(decodePlayCsv(Buffer.from(playCsv, "utf8"))), 7);
  assert.throws(() => sumPlayInstalls("Date,Autre\n2026-12-01,3"), /Daily User Installs/);
  assert.equal(sumPlayInstalls(""), 0);
});

const header = "Provider\tProvider Country\tSKU\tDeveloper\tTitle\tVersion\tProduct Type Identifier\tUnits\tDeveloper Proceeds\tBegin Date\tEnd Date\tCustomer Currency\tCountry Code\tCurrency of Proceeds\tApple Identifier";
const row = (type: string, units: number, id: string) => `APPLE\tFR\tsku\tDev\tApp\t1.0\t${type}\t${units}\t0\t12/01/2026\t12/01/2026\tEUR\tFR\tEUR\t${id}`;

test("App Store : seuls les premiers téléchargements comptent, par application", () => {
  const tsv = [header, row("1", 3, "6834322521"), row("1F", 2, "6834322521"), row("3F", 9, "6834322521"), row("7", 4, "6834322521"), row("1", 5, "6834322392"), row("1", 7, "999")].join("\n");
  assert.deepEqual(sumSalesDownloads(tsv), { client: 5, pro: 5 });
});

test("App Store : rapport vide = 0, colonnes inconnues = erreur, gzip décompressé", () => {
  assert.deepEqual(sumSalesDownloads(""), zero());
  assert.throws(() => sumSalesDownloads("a\tb\n1\t2"), /colonnes/);
  const tsv = `${header}\n${row("1", 2, "6834322521")}`;
  assert.equal(gunzipIfNeeded(zlib.gzipSync(tsv)), tsv);
  assert.equal(gunzipIfNeeded(Buffer.from(tsv)), tsv);
});

test("jeton App Store Connect : en-têtes, durée de 10 minutes et signature vérifiable", () => {
  const { privateKey, publicKey } = crypto.generateKeyPairSync("ec", { namedCurve: "P-256" });
  const pem = privateKey.export({ type: "pkcs8", format: "pem" }).toString();
  const token = appStoreToken("KEY123", "issuer-uuid", pem.replace(/\n/g, "\n"), 1_800_000_000);
  const [h, p, s] = token.split(".");
  assert.deepEqual(JSON.parse(Buffer.from(h, "base64url").toString()), { alg: "ES256", kid: "KEY123", typ: "JWT" });
  assert.deepEqual(JSON.parse(Buffer.from(p, "base64url").toString()), { iss: "issuer-uuid", iat: 1_800_000_000, exp: 1_800_000_600, aud: "appstoreconnect-v1" });
  assert.equal(crypto.verify("sha256", Uint8Array.from(Buffer.from(`${h}.${p}`)), { key: publicKey, dsaEncoding: "ieee-p1363" }, Uint8Array.from(Buffer.from(s, "base64url"))), true);
});

test("calendrier : mois et jours inclusifs, chemin du rapport Play, somme", () => {
  assert.deepEqual(monthsBetween("2026-11-30", "2027-02-03"), ["202611", "202612", "202701", "202702"]);
  assert.deepEqual(daysBetween("2026-12-30", "2027-01-01"), ["2026-12-30", "2026-12-31", "2027-01-01"]);
  assert.equal(playInstallsPath("com.wineshare.pro", "202612"), "stats/installs/installs_com.wineshare.pro_202612_overview.csv");
  assert.deepEqual(sumCounts([{ client: 1, pro: 2 }, { client: 3, pro: 4 }]), { client: 4, pro: 6 });
});

test("Google Play : installations jour par jour, dates invalides et colonnes absentes", () => {
  assert.deepEqual(playDailyInstalls(playCsv), { "2026-12-01": 4, "2026-12-02": 3 });
  assert.deepEqual(playDailyInstalls(""), {});
  assert.throws(() => playDailyInstalls("Autre,Daily User Installs\nx,1"), /Date/);
});
