#!/usr/bin/env node
// Réglages, synonymes et réindexation complète des index Algolia (spec recherche Algolia) : wineshare_establishments,
// wineshare_wines, wineshare_users. Les enregistrements sont construits par les MÊMES fonctions pures que les
// déclencheurs onWrite*Search (functions/src/search), compilées dans functions/lib : aucun e-mail, téléphone ni compteur n'est envoyé.
// Usage : ALGOLIA_ADMIN_KEY=… node tool/algolia/reindex.mjs --project wineshare-448aa [--dry-run]
//         (ou, depuis functions/ : ALGOLIA_ADMIN_KEY=… npm run algolia:reindex [-- --dry-run])
// --dry-run lit Firestore et affiche le NOMBRE d'enregistrements par index, sans rien envoyer à Algolia (ni clé requise).
// Idempotent : les réglages et les synonymes sont réécrits à l'identique, chaque index est remplacé en bloc
// (replaceAllObjects : copie dans un index temporaire par lots de 1000, puis bascule). Un objet dont le document n'est plus
// indexable (fiche masquée ou supprimée, compte supprimé ou pro) disparaît donc de l'index. Une écriture faite par un
// déclencheur pendant ces quelques secondes peut être écrasée par la bascule : relancer le script la rattrape.
// Environnement : ALGOLIA_ADMIN_KEY (clé d'administration, jamais journalisée), ALGOLIA_APP_ID (défaut OSJY4SX68Q).
// Prérequis : `npm run build --prefix functions` (le script charge les fonctions compilées de functions/lib ; le script
// npm le fait) et Application Default Credentials (gcloud auth application-default login) pour lire Firestore.
import { createRequire } from "node:module";

// Résolution depuis functions/ : `algoliasearch` n'a pas de point d'entrée par chemin de dossier, seulement par son nom.
const require = createRequire(new URL("../../functions/package.json", import.meta.url));
const admin = require("firebase-admin");
const { algoliasearch } = require("algoliasearch");
const { ALGOLIA_APP_ID_DEFAULT, SEARCH_INDEXES, recordOf } = require("./lib/search/records.js");
const { applySettings, replaceIndex } = require("./lib/search/admin.js");
const { describeError } = require("./lib/search/sync.js");

const i = process.argv.indexOf("--project");
const projectId = i === -1 ? undefined : process.argv[i + 1];
if (!projectId || projectId.startsWith("--")) { console.error("usage: reindex.mjs --project <id> [--dry-run]"); process.exit(1); }
const dryRun = process.argv.includes("--dry-run");
const appId = process.env.ALGOLIA_APP_ID || ALGOLIA_APP_ID_DEFAULT;
const adminKey = process.env.ALGOLIA_ADMIN_KEY;
if (!dryRun && !adminKey) { console.error("ALGOLIA_ADMIN_KEY absent de l'environnement (clé d'administration Algolia)."); process.exit(1); }

try {
  admin.initializeApp({ projectId });
  const db = admin.firestore();

  // Chaque collection est lue en une passe.
  const records = {};
  for (const kind of Object.keys(SEARCH_INDEXES)) { // le type porte le nom de sa collection
    const snap = await db.collection(kind).get();
    records[kind] = snap.docs.map((d) => recordOf(kind, d.id, d.data())).filter((r) => r !== null);
    console.log(`${SEARCH_INDEXES[kind]} : ${records[kind].length} enregistrement(s) sur ${snap.size} document(s)`);
  }
  if (dryRun) {
    console.log(`À blanc : rien envoyé à Algolia (projet ${projectId}). Relancer sans --dry-run pour écrire.`);
    process.exit(0);
  }

  const client = algoliasearch(appId, adminKey);
  for (const kind of Object.keys(SEARCH_INDEXES)) {
    await applySettings(client, kind);
    const written = await replaceIndex(client, kind, records[kind]);
    console.log(`${SEARCH_INDEXES[kind]} : réglages et synonymes écrits, ${written ? `${written} enregistrement(s) remplacés` : "aucun enregistrement : index laissé intact"}`);
  }
  console.log(`OK — application ${appId}, projet ${projectId}.`);
} catch (e) {
  // Jamais l'erreur elle-même : celles d'Algolia portent la requête, donc les enregistrements.
  console.error(`Échec : ${describeError(e)}`);
  process.exit(1);
}
