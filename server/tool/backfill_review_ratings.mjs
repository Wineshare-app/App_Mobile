#!/usr/bin/env node
// Reprise unique des notes d'avis : (1) recopie la note ACTUELLE de establishments/{id}/reviews/{uid} sur la publication qu'elle
// référence (posts/{postId}.establishmentRating), (2) recalcule rating / reviewsCount de chaque établissement depuis ses publications.
// Un avis sans postId, dont la publication est absente, d'un autre auteur ou d'un autre lieu, de note illisible, ou déjà noté, est listé et NON écrit.
// Les documents reviews/* ne sont pas supprimés (trace, lus par les anciens builds).
// Usage : node tool/backfill_review_ratings.mjs --project wineshare-448aa [--apply]
// À blanc par défaut. Prérequis : npm --prefix functions run build, Application Default Credentials.
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const admin = require("../functions/node_modules/firebase-admin");
const { aggregateOf, noteOf, sameAggregate } = require("../functions/lib/reviews/rating.js");

const i = process.argv.indexOf("--project");
const projectId = i === -1 ? undefined : process.argv[i + 1];
if (!projectId || projectId.startsWith("--")) { console.error("usage: backfill_review_ratings.mjs --project <id> [--apply]"); process.exit(1); }
const apply = process.argv.includes("--apply");
admin.initializeApp({ projectId });
const db = admin.firestore();

const copies = []; // { ref, note }
let skipped = 0;
const updates = []; // { ref, agg }
const ests = await db.collection("establishments").get();
for (const est of ests.docs) {
  const pending = new Map(); // postId → note recopiée (étape 1)
  for (const r of (await est.ref.collection("reviews").get()).docs) {
    const { postId, note } = r.data();
    const skip = (why) => { skipped++; console.log(`${why} ${est.id}/reviews/${r.id}`); };
    if (typeof postId !== "string" || postId === "") { skip("SANS POST"); continue; }
    const post = await db.collection("posts").doc(postId).get();
    if (!post.exists) { skip("POST ABSENT"); continue; }
    if (post.get("authorId") !== r.id) { skip("AUTRE AUTEUR"); continue; }
    if (post.get("establishmentId") !== est.id) { skip("AUTRE LIEU"); continue; }
    if (!Number.isInteger(note) || note < 1 || note > 5) { skip("NOTE ILLISIBLE"); continue; }
    if (post.get("establishmentRating") !== undefined) { skip("DÉJÀ NOTÉ"); continue; }
    copies.push({ ref: post.ref, note });
    console.log(`COPIE posts/${postId} ← ${note} (${est.id}/reviews/${r.id})`);
    pending.set(postId, note);
  }
  const published = await db.collection("posts").where("establishmentId", "==", est.id).where("status", "==", "published").get();
  const notes = published.docs.map((d) => noteOf({ ...d.data(), ...(pending.has(d.id) ? { establishmentRating: pending.get(d.id) } : {}) })).filter((n) => n !== null);
  const agg = aggregateOf(notes);
  if (sameAggregate(est.data(), agg)) continue;
  updates.push({ ref: est.ref, agg });
  console.log(`${est.id} : ${est.get("rating") ?? 0}/${est.get("reviewsCount") ?? 0} → ${agg.rating}/${agg.reviewsCount}`);
}
console.log(`${copies.length} note(s) recopiée(s), ${skipped} avis ignoré(s), ${updates.length} fiche(s) modifiée(s), projet ${projectId}.`);
if (!apply) {
  console.log("À blanc : rien d'écrit. Relancer avec --apply pour écrire.");
  process.exit(0);
}

for (let k = 0; k < copies.length; k += 250) {
  const batch = db.batch();
  for (const c of copies.slice(k, k + 250)) batch.update(c.ref, { establishmentRating: c.note });
  await batch.commit();
}
for (let k = 0; k < updates.length; k += 250) {
  const batch = db.batch();
  for (const u of updates.slice(k, k + 250)) batch.update(u.ref, { ...u.agg });
  await batch.commit();
}
