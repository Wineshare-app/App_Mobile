import { test } from "node:test";
import * as assert from "node:assert/strict";
import * as fs from "fs";
import * as path from "path";

/*
 * Garde statique, sur les sources : tout secret lu par le code d'une fonction exportée figure dans ses options
 * (`secrets`), qui seules le montent dans l'environnement d'exécution. Le code d'une fonction = les modules chargés par
 * chemin (`callableAdapter("callables/...")`, `requestAdapter(...)`, etc.), les modules importés par l'index et utilisés
 * dans sa déclaration (enveloppes, handlers), puis leurs imports relatifs, de proche en proche.
 */

const SRC = path.resolve(__dirname, "../../src");
const INDEXES = ["callables/index.ts", "https_requests/index.ts", "triggers/index.ts"];

/** Code sans commentaires, pour ne compter ni les imports ni les lectures commentés. */
const code = (file: string): string =>
  fs.readFileSync(file, "utf8").replace(/\/\*[\s\S]*?\*\//g, "").replace(/(^|[^:"'`])\/\/.*$/gm, "$1");

const resolveModule = (p: string): string | undefined =>
  [`${p}.ts`, path.join(p, "index.ts")].find((c) => fs.existsSync(c) && fs.statSync(c).isFile());

/** Secrets déclarés dans config/secrets.ts : constante -> nom, et tableau de paramètres -> constantes. */
function secretsCatalog() {
  const txt = code(path.join(SRC, "config/secrets.ts"));
  const names = new Map<string, string>();
  for (const m of txt.matchAll(/export const (\w+) = defineSecret\(\s*"([^"]+)"\s*\)/g)) names.set(m[1], m[2]);
  const groups = new Map<string, string[]>();
  for (const m of txt.matchAll(/export const (\w+): SecretParam\[\] = \[([^\]]*)\]/g)) {
    groups.set(m[1], m[2].split(",").map((s) => s.trim()).filter(Boolean));
  }
  return { names, groups };
}

/** Imports relatifs d'un module : chemin résolu par nom importé (pour l'index) et liste des modules (pour la suite). */
function importsOf(file: string): { byName: Map<string, string>; modules: string[] } {
  const txt = code(file);
  const byName = new Map<string, string>();
  const modules: string[] = [];
  for (const m of txt.matchAll(/import\s+(?:type\s+)?(?:\{([^}]*)\}|\*\s+as\s+(\w+)|(\w+))?\s*(?:,\s*\{([^}]*)\})?\s*from\s+["'](\.[^"']+)["']/g)) {
    const target = resolveModule(path.resolve(path.dirname(file), m[5]));
    if (!target) continue;
    modules.push(target);
    const names = [m[1], m[4]].filter(Boolean).join(",").split(",").map((s) => s.trim().split(/\s+as\s+/).pop()!.replace(/^type\s+/, "")).filter(Boolean);
    for (const n of [...names, m[2], m[3]].filter(Boolean) as string[]) byName.set(n, target);
  }
  for (const m of txt.matchAll(/(?:import\(\s*|require\(\s*)["'](\.[^"']+)["']/g)) {
    const target = resolveModule(path.resolve(path.dirname(file), m[1]));
    if (target) modules.push(target);
  }
  return { byName, modules };
}

/** Modules atteints depuis des points de départ, imports relatifs suivis de proche en proche (index exclus). */
function reach(starts: string[], exclude: Set<string>): Set<string> {
  const seen = new Set<string>();
  const todo = [...starts];
  while (todo.length) {
    const f = todo.pop()!;
    if (seen.has(f) || exclude.has(f)) continue;
    seen.add(f);
    todo.push(...importsOf(f).modules);
  }
  return seen;
}

/** Secrets lus dans un ensemble de modules : `readSecret(CONST)` et `CONST.value()`. */
function secretsRead(files: Set<string>, names: Map<string, string>): Set<string> {
  const read = new Set<string>();
  for (const f of files) {
    const txt = code(f);
    for (const m of txt.matchAll(/readSecret\(\s*(\w+)\s*\)|\b(\w+)\.value\(\)/g)) {
      const name = names.get(m[1] ?? m[2]);
      if (name) read.add(name);
    }
  }
  return read;
}

interface Endpoint { name: string; declared: Set<string>; read: Set<string> }

function endpoints(): Endpoint[] {
  const { names, groups } = secretsCatalog();
  const indexFiles = new Set(INDEXES.map((f) => path.join(SRC, f)));
  const out: Endpoint[] = [];
  for (const rel of INDEXES) {
    const file = path.join(SRC, rel);
    const txt = code(file);
    const { byName } = importsOf(file);
    const starts = [...txt.matchAll(/export const (\w+)\s*=/g)];
    starts.forEach((m, i) => {
      const statement = txt.slice(m.index!, starts[i + 1]?.index ?? txt.length);
      const declared = new Set<string>();
      const opt = statement.match(/secrets:\s*(\[[^\]]*\]|\w+)/);
      if (opt) {
        for (const tok of opt[1].replace(/[[\]]/g, "").split(",").map((s) => s.trim().replace(/^\.\.\./, "")).filter(Boolean)) {
          for (const c of groups.get(tok) ?? [tok]) if (names.has(c)) declared.add(names.get(c)!);
        }
      }
      const modules: string[] = [];
      for (const p of statement.matchAll(/["']((?:callables|https_requests|triggers)\/[^"']+)["']/g)) {
        const target = resolveModule(path.join(SRC, p[1]));
        assert.ok(target, `${m[1]} : module introuvable ${p[1]}`);
        modules.push(target);
      }
      for (const id of statement.matchAll(/\b(\w+)\b/g)) {
        const target = byName.get(id[1]);
        if (target) modules.push(target);
      }
      out.push({ name: m[1], declared, read: secretsRead(reach(modules, indexFiles), names) });
    });
  }
  return out;
}

test("l'analyse trouve toutes les fonctions et les lectures connues (garde non vide)", () => {
  const all = endpoints();
  assert.ok(all.length >= 40, `seulement ${all.length} fonctions trouvées`);
  const byName = new Map(all.map((e) => [e.name, e]));
  assert.ok(byName.get("revenueCatWebhook")?.read.has("REVENUECAT_WEBHOOK_AUTH"));
  assert.ok(byName.get("muxWebhook")?.read.has("MUX_WEBHOOK_SECRET"));
  assert.ok(byName.get("onWriteWineSearch")?.read.has("ALGOLIA_ADMIN_KEY"));
  assert.ok(byName.get("onCreatePostVideo")?.read.has("MUX_TOKEN_ID"));
  assert.ok(byName.get("sendResetPassword")?.read.has("MAILER_API_KEY"));
});

test("les deux formulaires de la landing passent par la vérification reCAPTCHA", () => {
  const byName = new Map(endpoints().map((e) => [e.name, e]));
  for (const name of ["onSendLandingPageMail", "onSendLandingPageMailDeleteAccount"]) {
    assert.ok(byName.get(name)?.read.has("RECAPTCHA_SECRET"), name);
  }
});

test("chaque fonction déclare tous les secrets que son code lit", () => {
  const missing = endpoints()
    .map((e) => ({ name: e.name, missing: [...e.read].filter((s) => !e.declared.has(s)) }))
    .filter((e) => e.missing.length > 0)
    .map((e) => `${e.name} : ${e.missing.join(", ")}`);
  assert.deepEqual(missing, [], `secrets lus mais non déclarés :\n${missing.join("\n")}`);
});
