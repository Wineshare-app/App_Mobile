// Outils communs aux tests des règles. Les fichiers de règles sont ceux du dépôt (dossier parent) ; la variable RULES_DIR
// permet de jouer les mêmes tests sur une autre copie des règles.
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { setLogLevel } from "firebase/app";

// Projet `demo-` : les émulateurs ne joignent aucun service réel.
export const PROJECT_ID = "demo-wineshare";

// Chaque refus attendu serait sinon journalisé par les SDK (Firestore, Realtime Database).
setLogLevel("silent");

const rulesDir = process.env.RULES_DIR ? pathToFileURL(`${resolve(process.env.RULES_DIR)}/`) : new URL("../", import.meta.url);
const rules = (file) => readFileSync(new URL(file, rulesDir), "utf8");

// Environnement de test sur les services demandés. Firestore est toujours chargé : les règles Storage le lisent
// (`firestore.get`) et les tests y posent leurs données de départ. Les fichiers de test s'exécutent l'un après l'autre
// (`--test-concurrency=1`) et chacun vide les données au départ.
export async function testEnv({ storage = false, database = false } = {}) {
  const env = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: rules("firestore.rules") },
    ...(storage ? { storage: { rules: rules("storage.rules") } } : {}),
    ...(database ? { database: { rules: rules("database.rules.json") } } : {}),
  });
  await env.clearFirestore();
  if (storage) await env.clearStorage();
  if (database) await env.clearDatabase();
  return env;
}

// Données de départ, écrites hors règles (comme le fait l'Admin SDK des Cloud Functions).
export async function seed(env, fn) {
  await env.withSecurityRulesDisabled(async (ctx) => fn(ctx));
}

// Clients d'un compte (uid nul : sans connexion ; claims facultatifs), créés une fois par environnement.
export function clients(env) {
  const cache = new Map();
  const get = (service, uid, claims) => {
    const key = `${service}|${uid}|${JSON.stringify(claims ?? {})}`;
    if (!cache.has(key)) {
      const ctx = uid == null ? env.unauthenticatedContext() : env.authenticatedContext(uid, claims ?? {});
      cache.set(key, ctx[service]());
    }
    return cache.get(key);
  };
  return {
    fs: (uid, claims) => get("firestore", uid, claims),
    st: (uid, claims) => get("storage", uid, claims),
    db: (uid, claims) => get("database", uid, claims),
  };
}
