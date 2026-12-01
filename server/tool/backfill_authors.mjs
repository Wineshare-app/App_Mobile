#!/usr/bin/env node
// Rattrapage unique : recopie prénom, nom et photo actuels de users/{uid} (comptes client) dans `author` de leurs posts
// et `sender` de leurs commentaires, avec la même fonction pure que onWriteUserBadges (functions/src/profile/author_snapshot.ts).
// Usage : node tool/backfill_authors.mjs --project wineshare-448aa [--apply]
// À blanc par défaut : liste les écritures sans rien écrire. --apply écrit, par lots de 500.
// Prérequis : `npm run build --prefix functions` (le script charge la fonction compilée de functions/lib) et
// Application Default Credentials (gcloud auth application-default login).
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const admin = require("../functions/node_modules/firebase-admin");
const { copyFields, identityToPropagate } = require("../functions/lib/profile/author_snapshot.js");

const i = process.argv.indexOf("--project");
const projectId = i === -1 ? undefined : process.argv[i + 1];
if (!projectId || projectId.startsWith("--")) { console.error("usage: backfill_authors.mjs --project <id> [--apply]"); process.exit(1); }
const apply = process.argv.includes("--apply");
admin.initializeApp({ projectId });
const db = admin.firestore();

// Tous les posts et commentaires sont lus en une passe.
const [posts, comments] = await Promise.all([db.collection("posts").get(), db.collectionGroup("commentary").get()]);
const copies = [
  ...posts.docs.map((d) => ({ ref: d.ref, prefix: "author", uid: d.get("authorId"), stored: d.get("author") })),
  ...comments.docs.map((d) => ({ ref: d.ref, prefix: "sender", uid: d.get("sender.id"), stored: d.get("sender") })),
].filter((c) => typeof c.uid === "string" && c.uid !== "" && !c.uid.includes("/"));

// Valeurs actuelles de chaque auteur ; identityToPropagate écarte les comptes non client et les copies déjà à jour.
const uids = [...new Set(copies.map((c) => c.uid))];
const users = uids.length ? await db.getAll(...uids.map((uid) => db.collection("users").doc(uid))) : [];
const userOf = new Map(users.map((u) => [u.id, u.data()]));

const writes = [];
for (const c of copies) {
  const identity = identityToPropagate(c.stored, userOf.get(c.uid));
  if (identity == null) continue;
  writes.push({ ref: c.ref, fields: copyFields(c.prefix, identity) });
  console.log(`${c.ref.path} ← ${JSON.stringify(identity)}`);
}
console.log(`${writes.length} écriture(s) sur ${copies.length} copie(s), ${uids.length} auteur(s), projet ${projectId}.`);
if (!apply) {
  console.log("À blanc : rien d'écrit. Relancer avec --apply pour écrire.");
  process.exit(0);
}

for (let k = 0; k < writes.length; k += 500) {
  const batch = db.batch();
  for (const w of writes.slice(k, k + 500)) batch.update(w.ref, w.fields);
  await batch.commit();
}
console.log(`OK — ${writes.length} écriture(s) appliquée(s).`);
