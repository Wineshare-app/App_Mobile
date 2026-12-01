import { test } from "node:test";
import * as assert from "node:assert/strict";
import * as fs from "fs";
import * as path from "path";
import { landingBase } from "../runtime/landing_guard";

/*
 * `LANDING_URL` ouvre les trois points d'entrée de la landing (fermés en 404 sans elle) et fixe la base des liens envoyés
 * par e-mail. Elle vient du fichier dotenv que le déploiement charge pour le projet (`functions/.env.<projet>`).
 */
const DOTENV = path.resolve(__dirname, "../../.env.wineshare-448aa");

function dotenv(file: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const line of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m) out[m[1]] = m[2].replace(/^"(.*)"$/, "$1");
  }
  return out;
}

test("le déploiement sur wineshare-448aa ouvre la landing sur son URL https", () => {
  assert.ok(fs.existsSync(DOTENV), "functions/.env.wineshare-448aa absent");
  assert.equal(landingBase(dotenv(DOTENV).LANDING_URL ?? ""), "https://wineshare-448aa.web.app");
});
