#!/usr/bin/env node
// Seed idempotent des données de la maquette. Usage : node tool/seed/seed.mjs --project wineshare-448aa [--only users,follows,friendships]
// --only limite l'écriture à des sections : establishments, wines, events, promotions, articles, posts, users, wineList,
// commentary, follows, friendships. Sur une base vivante, NE PAS relancer le seed complet : `posts` réécrirait createdAt,
// likeCount et replyCount ; rating / reviewsCount des établissements sont calculés par la function onWritePostRating (absents du seed).
// Auth : Application Default Credentials (gcloud auth application-default login). Dépendances : functions/node_modules (npm ci --prefix functions).
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { establishments, wines, events, promotions, articles, posts, comments, users, follows, friendships } from "./data.mjs";

const require = createRequire(import.meta.url);
const admin = require("../../functions/node_modules/firebase-admin");

const i = process.argv.indexOf("--project");
const projectId = i === -1 ? undefined : process.argv[i + 1];
if (!projectId || projectId.startsWith("--")) { console.error("usage: seed.mjs --project <id>"); process.exit(1); }
const SECTIONS = ["establishments", "wines", "events", "promotions", "articles", "posts", "users", "wineList", "commentary", "follows", "friendships"];
const o = process.argv.indexOf("--only");
const only = o === -1 ? SECTIONS : process.argv[o + 1]?.split(",") ?? [];
const unknown = only.filter((x) => !SECTIONS.includes(x));
if (only.length === 0 || unknown.length) { console.error(`--only : sections inconnues ${unknown.join(",")} (attendu : ${SECTIONS.join(",")})`); process.exit(1); }
const wants = (section) => only.includes(section);
admin.initializeApp({ projectId });
const db = admin.firestore();

// Compteurs calculés depuis leurs sources de vérité (`posts`, `friendships`), injectés dans les users avant écriture.
// `badgeXp` n'est jamais écrit ici : le trigger onWriteUserBadges le dérive de ces compteurs.
const postCountByAuthor = {};
const wineIdsByAuthor = {};
const establishmentIdsByAuthor = {};
for (const p of posts) {
  postCountByAuthor[p.authorId] = (postCountByAuthor[p.authorId] ?? 0) + 1;
  if (p.wineId != null) (wineIdsByAuthor[p.authorId] ??= new Set()).add(p.wineId);
  if (p.establishmentId) (establishmentIdsByAuthor[p.authorId] ??= new Set()).add(p.establishmentId);
}
const friendCountOf = {};
for (const f of friendships) {
  if (f.status !== "accepted") continue;
  for (const uid of [f.from, f.to]) friendCountOf[uid] = (friendCountOf[uid] ?? 0) + 1;
}
const seededUsers = users.map((u) => {
  const computedPostCount = postCountByAuthor[u.id] ?? 0;
  assert.strictEqual(u.userData.postCount, computedPostCount, `postCount mismatch for ${u.id}: hard-coded ${u.userData.postCount} vs computed ${computedPostCount}`);
  return { ...u, userData: { ...u.userData, wineCount: wineIdsByAuthor[u.id]?.size ?? 0,
    establishmentCount: establishmentIdsByAuthor[u.id]?.size ?? 0, friendCount: friendCountOf[u.id] ?? 0 } };
});

const collections = { establishments, wines, events, promotions, articles, posts, users: seededUsers };
let count = 0;
for (const [name, docs] of Object.entries(collections)) {
  if (!wants(name)) continue;
  const batch = db.batch();
  for (const { id, ...data } of docs) {
    // Un vrai compte porte son `id` dans le document (UserModel.id ; « Débloquer » plantait sur un seed sans lui).
    const fields = name === "users" ? { id, ...data } : data;
    batch.set(db.collection(name).doc(id), { ...fields, seed: true, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
    count++;
  }
  await batch.commit();
  console.log(`${name}: ${docs.length} documents`);
}

// Entrées de carte (spec carte des vins pro §2.3) : une par vin × établissement, id = wineId, rank = ordre du seed.
if (wants("wineList")) {
const wb = db.batch();
let wineEntries = 0;
wines.forEach((w, rank) => {
  for (const estId of w.establishmentIds) {
    wb.set(db.collection("establishments").doc(estId).collection("wineList").doc(w.id), {
      wineId: w.id, name: w.name, region: w.region, appellation: w.appellation, country: w.country,
      ...(w.glassPrice != null ? { glassPrice: w.glassPrice } : {}),
      ...(w.bottlePrice != null ? { bottlePrice: w.bottlePrice } : {}),
      ...(w.image ? { image: w.image } : {}),
      rank, seed: true, updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    wineEntries++;
    count++;
  }
});
await wb.commit();
console.log(`wineList: ${wineEntries} entrées`);
}

if (wants("commentary")) {
const cb = db.batch();
for (const { id, postId, ...data } of comments) {
  cb.set(db.collection("posts").doc(postId).collection("commentary").doc(id), { ...data, senderRef: db.collection("users").doc(data.sender.id), seed: true }, { merge: true });
  count++;
}
await cb.commit();
console.log(`commentary: ${comments.length} documents`);
}

if (wants("follows")) {
const fb = db.batch();
for (const [me, other] of follows) {
  const stamp = { createdAt: admin.firestore.FieldValue.serverTimestamp(), seed: true };
  fb.set(db.collection("users").doc(me).collection("following").doc(other), stamp, { merge: true });
  fb.set(db.collection("users").doc(other).collection("followers").doc(me), stamp, { merge: true });
  count += 2;
}
await fb.commit();
console.log(`follows: ${follows.length} arêtes`);
}

// Amitiés (spec réseau §2.1) : un document par paire, id = uids triés joints par « _ ».
if (wants("friendships")) {
const frb = db.batch();
for (const { from, to, status, sentAt, acceptedAt } of friendships) {
  const participants = [from, to].sort();
  frb.set(db.collection("friendships").doc(participants.join("_")), {
    participants, from, to, status, sentAt, ...(acceptedAt ? { acceptedAt } : {}), seed: true,
  }, { merge: true });
  count++;
}
await frb.commit();
console.log(`friendships: ${friendships.length} documents`);
}

console.log(`OK — ${count} documents upsertés sur ${projectId}`);
