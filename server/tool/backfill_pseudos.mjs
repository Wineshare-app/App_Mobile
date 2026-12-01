#!/usr/bin/env node
// Reprise unique des pseudos : pour chaque users/{uid} où pseudo != null, écrit users.pseudoLower et réserve pseudos/{minuscules} = { uid }.
// Les doublons (même pseudo à la casse près) et les pseudos hors format ^[a-zA-Z0-9._]{3,20}$ sont listés pour arbitrage manuel et NON écrits.
// Usage : node tool/backfill_pseudos.mjs --project wineshare-448aa [--apply]
// À blanc par défaut. À lancer avant le déploiement des apps. Prérequis : Application Default Credentials.
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const admin = require("../functions/node_modules/firebase-admin");

const i = process.argv.indexOf("--project");
const projectId = i === -1 ? undefined : process.argv[i + 1];
if (!projectId || projectId.startsWith("--")) { console.error("usage: backfill_pseudos.mjs --project <id> [--apply]"); process.exit(1); }
const apply = process.argv.includes("--apply");
admin.initializeApp({ projectId });
const db = admin.firestore();

const snap = await db.collection("users").where("pseudo", "!=", null).get();
const byLower = new Map();
const invalid = [];
for (const d of snap.docs) {
  const pseudo = d.get("pseudo");
  if (typeof pseudo !== "string" || !/^[a-zA-Z0-9._]{3,20}$/.test(pseudo)) { invalid.push(`${d.id} « ${pseudo} »`); continue; }
  const lower = pseudo.toLowerCase();
  byLower.set(lower, [...(byLower.get(lower) ?? []), { ref: d.ref, uid: d.id, pseudo, pseudoLower: d.get("pseudoLower") }]);
}

const writes = [];
for (const [lower, owners] of byLower) {
  if (owners.length > 1) { console.log(`DOUBLON ${lower} : ${owners.map((o) => `${o.uid} « ${o.pseudo} »`).join(", ")}`); continue; }
  const o = owners[0];
  const reservation = db.collection("pseudos").doc(lower);
  const taken = await reservation.get();
  if (taken.exists && taken.get("uid") !== o.uid) { console.log(`DÉJÀ RÉSERVÉ ${lower} par ${taken.get("uid")} (compte ${o.uid} « ${o.pseudo} »)`); continue; }
  if (o.pseudoLower === lower && taken.exists) continue;
  writes.push({ o, lower, reservation });
  console.log(`${o.uid} « ${o.pseudo} » → pseudoLower=${lower}, pseudos/${lower}`);
}
for (const x of invalid) console.log(`HORS FORMAT ${x}`);
console.log(`${writes.length} compte(s) à reprendre sur ${snap.size}, ${invalid.length} hors format, projet ${projectId}.`);
if (!apply) {
  console.log("À blanc : rien d'écrit. Relancer avec --apply pour écrire.");
  process.exit(0);
}

for (let k = 0; k < writes.length; k += 250) {
  const batch = db.batch();
  for (const w of writes.slice(k, k + 250)) {
    batch.update(w.o.ref, { pseudoLower: w.lower });
    batch.set(w.reservation, { uid: w.o.uid });
  }
  await batch.commit();
}
