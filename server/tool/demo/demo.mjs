#!/usr/bin/env node
// Jeu de démonstration « La Vigne Bleue » (1 compte pro + 1 compte client + 4 profils d'appoint + contenu).
//   node tool/demo/demo.mjs                  plan À BLANC (n'écrit rien)
//   node tool/demo/demo.mjs --apply          crée le jeu (refuse si déjà présent)
//   node tool/demo/demo.mjs --purge          liste ce qui serait supprimé ; --purge --apply supprime tout
// Options : --images <dossier> (photos JPEG, nommées comme dans data.mjs), --project <id> (défaut wineshare-448aa).
// Auth : identifiants par défaut de l'application (GOOGLE_CLOUD_QUOTA_PROJECT=wineshare-448aa). Dépendances : npm ci --prefix functions.
import { createRequire } from "node:module";
import { randomInt, randomUUID } from "node:crypto";
import { existsSync, readFileSync, writeFileSync, chmodSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { ACCOUNTS, CLIENTS, HUGO, EST_ID, PHOTO_NAMES, build } from "./data.mjs";

const require = createRequire(import.meta.url);
const admin = require("../../functions/node_modules/firebase-admin");
const { Timestamp, FieldValue } = admin.firestore;

const argv = process.argv.slice(2);
const flag = (n) => argv.includes(n);
const opt = (n, def) => { const i = argv.indexOf(n); return i === -1 ? def : argv[i + 1]; };
const APPLY = flag("--apply"), PURGE = flag("--purge");
const projectId = opt("--project", "wineshare-448aa");
const imagesDir = path.resolve(opt("--images", fileURLToPath(new URL("./images", import.meta.url))));
const bucketName = `${projectId}.firebasestorage.app`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

admin.initializeApp({ projectId, storageBucket: bucketName, databaseURL: `https://${projectId}-default-rtdb.europe-west1.firebasedatabase.app` });
const db = admin.firestore();
db.settings({ ignoreUndefinedProperties: true });
const auth = admin.auth();

const CLIENT_KEYS = Object.keys(CLIENTS);
const APPOINT = CLIENT_KEYS.filter((k) => CLIENTS[k].uid); // profils sans compte Auth
const APPOINT_UIDS = APPOINT.map((k) => CLIENTS[k].uid);
const pairId = (a, b) => [a, b].sort().join("_");
// Tiré une fois : le contrôle préalable et l'écriture doivent viser le même referral_codes/{code}.
const REFERRAL = Array.from({ length: 6 }, () => "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"[randomInt(32)]).join("");

// Documents du jeu qui existent déjà (pseudo ou code de parrainage d'un vrai compte, reste d'un jeu précédent) :
// un set() les écraserait. Les stats sont exclues (les déclencheurs de likes en créent pendant l'écriture).
async function alreadyThere(stages) {
  const refs = STAGE_ORDER.filter((s) => s !== "stats").flatMap((s) => (stages[s] ?? []).map(([p]) => db.doc(p)));
  const taken = [];
  for (let i = 0; i < refs.length; i += 100) for (const s of await db.getAll(...refs.slice(i, i + 100))) if (s.exists) taken.push(s.ref.path);
  return taken;
}

async function accountByEmail(email) {
  try { return await auth.getUserByEmail(email); } catch (e) { if (e.code === "auth/user-not-found") return null; throw e; }
}

// ---------------------------------------------------------------- construction des opérations
function buildStages(U, imgUrl) {
  const d = build(new Date());
  const now = new Date();
  const ts = (x) => Timestamp.fromDate(x);
  const ref = (p) => db.doc(p);
  const uid = (k) => U[k];
  const img = (name) => { const url = imgUrl(name); return url ? { url, compressedUrl: url } : undefined; };
  const logoUrl = imgUrl(HUGO.logo);
  const est = d.establishment;
  const S = {}; // stage -> [[path, data]]
  const w = (stage, p, data) => (S[stage] ??= []).push([p, data]);
  const gen = {};

  // Compteurs : calculés depuis les sources (posts, amitiés, arêtes), pas codés en dur.
  const byAuthor = (k) => d.posts.filter((p) => p.author === k);
  const friendCount = (k) => d.friendships.filter((f) => f.status === "accepted" && (f.from === k || f.to === k)).length;
  const followerCount = (k) => d.follows.filter(([, o]) => o === k).length;
  const followingCount = (k) => d.follows.filter(([m]) => m === k).length;

  // Utilisateurs clients
  for (const k of CLIENT_KEYS) {
    const c = CLIENTS[k];
    const posts = byAuthor(k);
    const created = ts(new Date(now.getTime() - c.createdDaysAgo * 86400e3));
    const referralCode = k === "camille" ? REFERRAL : undefined;
    gen.referralCode = referralCode ?? gen.referralCode;
    w("users", `users/${uid(k)}`, {
      id: uid(k), email: c.email, phone: null, credentialAppleClientID: null, firstname: c.first, lastname: c.last, pseudo: c.pseudo, pseudoLower: c.pseudo,
      ...(k === "camille" ? { birthdate: ts(new Date(Date.UTC(1994, 2, 12))) } : {}),
      userProfileImage: img(c.avatar), profileImage: imgUrl(c.avatar), userType: "client",
      cguAccepted: true, cguAcceptedDate: created, profilCompleted: true, createdAt: created,
      userData: { city: "Paris", bio: c.bio, vipPoints: c.vipBase, ...(referralCode ? { referralCode } : {}), badges: [], postCount: posts.length,
        wineCount: new Set(posts.map((p) => p.wineId)).size, friendCount: friendCount(k), followerCount: followerCount(k), followingCount: followingCount(k) },
    });
    w("users", `pseudos/${c.pseudo}`, { uid: uid(k) });
    if (referralCode) w("users", `referral_codes/${referralCode}`, { uid: uid(k), createdAt: ts(created.toDate()) });
    if (!c.uid) { // compte connectable : documents de métadonnées du squelette
      w("users", `users/${uid(k)}/metadata/security`, { cguAccepted: true, cguAcceptedDate: created, profilCompleted: true, createdAt: created });
      w("users", `users/${uid(k)}/metadata/metadata`, { createdAt: created, cguAccepted: true, cguAcceptedDate: created, bloquedUsers: [], enablePushNotification: false, fcmToken: null, permissionLaunched: true });
      w("users", `users/${uid(k)}/metadata/stripe`, {});
      w("users", `users/${uid(k)}/metadata/notifications`, {});
    }
  }
  // Utilisateur pro
  const hCreated = ts(new Date(now.getTime() - 60 * 86400e3));
  w("users", `users/${uid("hugo")}`, {
    id: uid("hugo"), email: ACCOUNTS.hugo.email, phone: HUGO.phone, phoneNumber: { phoneNumber: HUGO.phone, dialCode: "+33", isoCode: "FR" }, credentialAppleClientID: null,
    userType: "pro", cguAccepted: true, cguAcceptedDate: hCreated, profilCompleted: true, createdAt: hCreated, firstname: HUGO.first, lastname: HUGO.last, pseudo: HUGO.pseudo,
    userProfileImage: logoUrl ? { url: logoUrl, compressedUrl: null } : undefined, online: false,
  });
  w("users", `users/${uid("hugo")}/metadata/security`, { cguAccepted: true, cguAcceptedDate: hCreated, profilCompleted: true, createdAt: hCreated });
  w("users", `users/${uid("hugo")}/metadata/metadata`, { createdAt: hCreated, cguAccepted: true, cguAcceptedDate: hCreated, enablePushNotification: false, fcmToken: null, permissionLaunched: true });
  w("users", `users/${uid("hugo")}/metadata/stripe`, {});
  w("users", `users/${uid("hugo")}/metadata/notifications`, {});
  w("users", `kyb/${uid("hugo")}`, { lastName: HUGO.last, firstName: HUGO.first, companyName: est.name, identityDocPath: null, kbisDocPath: null, license4DocPath: null,
    kybStatus: "APPROVED", rejectionReason: null, submittedAt: null, reviewedAt: FieldValue.serverTimestamp(), reviewedBy: "reprise", migrated: true });

  // Fiche, carte, évènements, promotions (premium dès la création)
  const { logo, images, ...estRest } = est;
  w("catalog", `establishments/${EST_ID}`, { ...estRest, images: images.map(imgUrl).filter(Boolean), logoUrl: logoUrl, ownerUid: uid("hugo"), createdAt: ts(est.createdAt), updatedAt: ts(est.updatedAt) });
  d.wines.forEach((wn, rank) => {
    const image = imgUrl(wn.image);
    w("catalog", `wines/${wn.id}`, { name: wn.name, region: wn.region, appellation: wn.appellation, country: wn.country, color: wn.color, image, establishmentIds: [EST_ID], createdAt: ts(now) });
    w("catalog", `establishments/${EST_ID}/wineList/${wn.id}`, { name: wn.name, region: wn.region, appellation: wn.appellation, country: wn.country, glassPrice: wn.glassPrice, bottlePrice: wn.bottlePrice,
      image, rank, wineId: wn.id, createdAt: ts(now), updatedAt: ts(now) });
  });
  for (const { id, image, startAt, endAt, createdAt, updatedAt, ...e } of d.events)
    w("catalog", `events/${id}`, { ...e, startAt: ts(startAt), endAt: ts(endAt), image: imgUrl(image), establishmentId: EST_ID, establishmentName: est.name, city: est.city, address: est.address,
      partner: false, free: true, vipCost: 0, createdAt: ts(createdAt), updatedAt: ts(updatedAt) });
  for (const { id, image, startAt, validUntil, createdAt, updatedAt, ...p } of d.promotions)
    w("catalog", `promotions/${id}`, { ...p, image: imgUrl(image), startAt: ts(startAt), validUntil: ts(validUntil), establishmentId: EST_ID, createdAt: ts(createdAt), updatedAt: ts(updatedAt) });

  // Vins dégustés (dérivé écrit par l'app à la création du post)
  const first = {};
  for (const p of [...d.posts].sort((a, b) => a.createdAt - b.createdAt)) first[`${p.author}/${p.wineId}`] ??= p;
  for (const [key, p] of Object.entries(first)) w("tasted", `users/${uid(p.author)}/tastedWines/${p.wineId}`, { createdAt: ts(p.createdAt) });

  // Publications (une par une, voir run) : compteurs finaux = vraies lignes écrites ensuite
  const wineName = Object.fromEntries(d.wines.map((x) => [x.id, x.name]));
  const likeN = (id) => d.likes.filter((l) => l.post === id).length;
  const replyN = (id) => d.comments.filter((c) => c.post === id).length;
  const sender = (k) => k === "hugo"
    ? { id: uid("hugo"), firstname: est.name, lastname: "", userProfileImage: logoUrl ? { url: logoUrl, compressedUrl: null } : undefined, badge: null }
    : { id: uid(k), firstname: CLIENTS[k].first, lastname: CLIENTS[k].last, userProfileImage: img(CLIENTS[k].avatar), badge: null };
  for (const p of [...d.posts].sort((a, b) => a.createdAt - b.createdAt)) {
    const photo = imgUrl(p.photo);
    w("posts", `posts/${p.id}`, { authorId: uid(p.author), establishmentId: EST_ID, author: sender(p.author),
      establishment: { id: EST_ID, name: est.name, city: est.city, lat: est.location.lat, lng: est.location.lng },
      wineId: p.wineId, wineName: wineName[p.wineId], rating: p.rating, establishmentRating: p.establishmentRating, description: p.description,
      media: photo ? [{ type: "photo", url: photo, thumbnailUrl: null, hlsUrl: null }] : [], createdAt: ts(p.createdAt),
      likeCount: likeN(p.id), replyCount: replyN(p.id), shareCount: 0, status: "published", seed: true });
  }
  for (const l of d.likes) w("likes", `users/${uid(l.user)}/likes/${l.post}`, { postId: l.post, createdAt: ts(l.createdAt), seed: true });
  for (const c of d.comments) w("commentary", `posts/${c.post}/commentary/${c.id}`, { sender: sender(c.author), senderRef: ref(`users/${uid(c.author)}`), commentary: c.text, note: c.note,
    sendAt: ts(c.sendAt), likedBy: [], likeCount: 0, metadata: c.replyTo ? { replyTo: { commentId: c.replyTo, name: c.replyToName } } : null, seed: true });
  for (const f of d.friendships) {
    const participants = [uid(f.from), uid(f.to)].sort();
    w("social", `friendships/${participants.join("_")}`, { participants, from: uid(f.from), to: uid(f.to), status: f.status, sentAt: ts(f.sentAt),
      ...(f.acceptedAt ? { acceptedAt: ts(f.acceptedAt) } : {}), ...(f.status === "accepted" ? { seed: true } : {}) });
  }
  const followAt = ts(new Date(now.getTime() - 30 * 86400e3));
  for (const [m, o] of d.follows) {
    w("social", `users/${uid(m)}/following/${uid(o)}`, { createdAt: followAt, seed: true });
    w("social", `users/${uid(o)}/followers/${uid(m)}`, { createdAt: followAt, seed: true });
  }
  for (const r of d.reservations) w("reservations", `users/${uid(r.user)}/reservations/${r.event}`, { eventId: r.event, vipCost: 0, createdAt: ts(r.at) });

  d.chats.forEach((c, ci) => {
    const id = pairId(uid(c.a), uid(c.b));
    const last = c.messages[c.messages.length - 1];
    const other = (s) => (s === c.a ? c.b : c.a);
    const msg = (m, isLast) => ({ id: null, tchatId: id, senderId: uid(m.sender), messageType: "text", replyTo: null, content: m.text, metadata: {}, media: null,
      readBy: isLast ? c.seenByLast.map(uid) : [uid(m.sender), uid(other(m.sender))], deleteBy: [], sendAt: ts(m.sendAt), sendStatus: "send", fromWeb: false, reactions: [] });
    w("tchat", `tchat/${id}`, { type: "oneToOne", isGroup: false, participants: [uid(c.creator), uid(other(c.creator))], adminId: uid(c.creator), restrictTchatUntilAccepted: false,
      lastMessage: msg(last, true), lastMessageSentAt: ts(last.sendAt), lastMessageSeenBy: c.seenByLast.map(uid), deletedMessageHistory: {} });
    for (const m of c.messages) w("tchat", `tchat/${id}/messages/demo-msg-${ci + 1}-${String(m.n).padStart(2, "0")}`, msg(m, m === last));
  });

  for (const n of d.notifications) {
    const a = CLIENTS[n.actor];
    w("notifications", `users/${uid(n.to)}/notifications/${n.id}`, { type: n.type, title: `${a.first} ${a.last}`, body: n.body, avatarUrl: imgUrl(a.avatar) ?? null,
      ...(n.excerpt ? { excerpt: n.excerpt } : {}), route: n.route, actorId: uid(n.actor), isRead: n.isRead, sendAt: ts(n.at) });
  }
  for (const a of d.articles) { const { id, image, publishedAt, ...x } = a; w("blog", `articles/${id}`, { ...x, image: imgUrl(image), publishedAt: ts(publishedAt) }); }
  for (const s of d.stats) { const { id, ...v } = s; w("stats", `establishments/${EST_ID}/stats/${id}`, v); }
  return { stages: S, data: d, gen };
}

const STAGE_ORDER = ["users", "catalog", "blog", "tasted", "posts", "likes", "commentary", "social", "reservations", "tchat", "notifications", "stats"];
const PACE = { posts: 1500 };
const collKey = (p) => p.split("/").filter((_, i) => i % 2 === 0).join("/");

async function runStage(name, ops) {
  if (PACE[name]) { for (const [p, data] of ops) { await db.doc(p).set({ ...data, demo: true }); await sleep(PACE[name]); } return; }
  for (let i = 0; i < ops.length; i += 400) {
    const b = db.batch();
    for (const [p, data] of ops.slice(i, i + 400)) b.set(db.doc(p), { ...data, demo: true });
    await b.commit();
  }
}

// ---------------------------------------------------------------- photos
const present = PHOTO_NAMES.filter((n) => existsSync(path.join(imagesDir, n)));
const missing = PHOTO_NAMES.filter((n) => !present.includes(n));
const tokens = Object.fromEntries(present.map((n) => [n, randomUUID()]));
const storagePath = (n) => `demo/${n}`;
const downloadUrl = (n) => `https://firebasestorage.googleapis.com/v0/b/${bucketName}/o/${encodeURIComponent(storagePath(n))}?alt=media&token=${tokens[n]}`;
const warned = new Set();
const imgUrl = (n) => {
  if (n && present.includes(n)) return downloadUrl(n);
  if (n && !warned.has(n)) { warned.add(n); console.warn(`AVERTISSEMENT : photo absente (${n}), document écrit sans image.`); }
  return undefined;
};

// ---------------------------------------------------------------- mode à blanc / création
async function planOrApply() {
  let camille = null, hugo = null, estExists = null;
  try {
    [camille, hugo] = await Promise.all([accountByEmail(ACCOUNTS.camille.email), accountByEmail(ACCOUNTS.hugo.email)]);
    estExists = (await db.doc(`establishments/${EST_ID}`).get()).exists;
  } catch (e) {
    if (APPLY) throw e;
    console.warn(`(vérification des comptes impossible en lecture : ${e.message.split("\n")[0]})`);
  }
  const blocked = [camille && `compte ${ACCOUNTS.camille.email}`, hugo && `compte ${ACCOUNTS.hugo.email}`, estExists && `fiche ${EST_ID}`].filter(Boolean);
  if (APPLY && blocked.length) { console.error(`REFUS : ${blocked.join(", ")} existe déjà. Purger d'abord : node tool/demo/demo.mjs --purge --apply`); process.exit(1); }

  const U = { camille: camille?.uid ?? "<uid-camille>", hugo: hugo?.uid ?? "<uid-hugo>", ...Object.fromEntries(APPOINT.map((k) => [k, CLIENTS[k].uid])) };
  let taken = null;
  try { taken = await alreadyThere(buildStages(U, imgUrl).stages); } catch (e) {
    if (APPLY) throw e;
    console.warn(`(contrôle des documents existants impossible : ${e.message.split("\n")[0]})`);
  }
  if (taken?.length) {
    console.error(`${APPLY ? "REFUS" : "ATTENTION"} : ${taken.length} document(s) du jeu existent déjà (${taken.slice(0, 6).join(", ")}${taken.length > 6 ? ", …" : ""}).`);
    if (APPLY) process.exit(1);
  }
  let creds = null;
  if (APPLY) {
    const pwd = () => { const A = "abcdefghjkmnpqrstuvwxyzABCDEFGHJKMNPQRSTUVWXYZ23456789"; const s = Array.from({ length: 13 }, () => A[randomInt(A.length)]); s.splice(randomInt(1, 12), 0, "-"); return s.join(""); };
    creds = {};
    for (const k of ["hugo", "camille"]) {
      const password = pwd();
      const u = await auth.createUser({ email: ACCOUNTS[k].email, password, emailVerified: true, displayName: ACCOUNTS[k].displayName });
      U[k] = u.uid; creds[k] = { email: ACCOUNTS[k].email, password, uid: u.uid };
    }
    const file = path.join(imagesDir, "..", "comptes-demo.json");
    writeFileSync(file, JSON.stringify(creds, null, 2), { mode: 0o600 }); chmodSync(file, 0o600);
    console.log(`Comptes Auth créés (e-mail vérifié). Identifiants (mots de passe non affichés) : ${path.resolve(file)}`);
  }
  const { stages, data, gen } = buildStages(U, imgUrl);

  if (!APPLY) {
    console.log(`=== PLAN À BLANC (rien n'est écrit) — projet ${projectId}, ${data.today} ===`);
    console.log(`Comptes de connexion : ${ACCOUNTS.hugo.email} (pro, Hugo Bertrand) ${hugo ? "[EXISTE DÉJÀ]" : ""} ; ${ACCOUNTS.camille.email} (client, Camille Laurent) ${camille ? "[EXISTE DÉJÀ]" : ""}`);
    console.log(`Profils d'appoint (documents users seulement) : ${APPOINT_UIDS.join(", ")}`);
    console.log(`Fiche ${EST_ID} : ${estExists === null ? "non vérifiée" : estExists ? "EXISTE DÉJÀ" : "absente"}`);
    let total = 0;
    for (const s of STAGE_ORDER) {
      const counts = {};
      for (const [p] of stages[s] ?? []) counts[collKey(p)] = (counts[collKey(p)] ?? 0) + 1;
      const n = (stages[s] ?? []).length; total += n;
      console.log(`\n[${s}] ${n} documents${PACE[s] ? ` (un par un, ${PACE[s]} ms d'écart)` : ""}`);
      for (const [k, v] of Object.entries(counts)) console.log(`   ${k.padEnd(34)} ${v}`);
    }
    console.log(`\nTOTAL : ${total} documents (chacun avec demo: true) + 2 comptes Auth`);
    console.log(`Storage (${bucketName}, préfixe demo/) : ${present.length} fichiers à téléverser depuis ${imagesDir}`);
    if (missing.length) console.log(`Photos absentes (${missing.length}) : ${missing.join(", ")}`);
    console.log(`Dates : publications du ${data.posts[0].createdAt.toISOString().slice(0, 10)} au ${data.posts.at(-1).createdAt.toISOString().slice(0, 10)} ; évènements : ${data.events.map((e) => e.startAt.toISOString().slice(0, 10)).join(", ")} ; promotions jusqu'au ${data.promotions.map((p) => p.validityLabel.replace("Valable jusqu'au ", "")).join(" et ")}`);
    console.log("Avec --apply : écrit tout cela ; --purge : liste/supprime le jeu.");
    return;
  }

  try {
    const bucket = admin.storage().bucket();
    for (const n of present) {
      await bucket.file(storagePath(n)).save(readFileSync(path.join(imagesDir, n)), { contentType: "image/jpeg", metadata: { metadata: { firebaseStorageDownloadTokens: tokens[n] } } });
    }
    console.log(`Storage : ${present.length} fichiers téléversés sous demo/`);
    for (const s of STAGE_ORDER) {
      if (s === "stats") await waitForServer(data.posts.length);
      await runStage(s, stages[s] ?? []);
      console.log(`${s}: ${(stages[s] ?? []).length} documents`);
    }
    await report(U);
  } catch (e) {
    console.error(`ÉCHEC en cours d'écriture : ${e.stack ?? e}\nLe jeu est partiel : le purger avec --purge --apply avant de relancer.`);
    process.exit(1);
  }
}

// Attend que onWritePostRating ait calculé la note de la fiche, puis laisse les déclencheurs de likes se terminer,
// pour que les statistiques écrites en dernier (set sans fusion) écrasent leurs +1 du jour.
async function waitForServer(nPosts) {
  console.log("Attente des déclencheurs du serveur (note de la fiche)…");
  const t0 = Date.now();
  while (Date.now() - t0 < 180000) {
    if ((await db.doc(`establishments/${EST_ID}`).get()).data()?.reviewsCount === nPosts) break;
    await sleep(5000);
  }
  if (Date.now() - t0 >= 180000) console.warn("AVERTISSEMENT : note de la fiche non calculée après 180 s ; statistiques écrites quand même.");
  await sleep(30000);
}

async function report(U) {
  const e = (await db.doc(`establishments/${EST_ID}`).get()).data();
  const c = (await db.doc(`users/${U.camille}`).get()).data();
  console.log(`\nVérification : fiche rating=${e?.rating} reviewsCount=${e?.reviewsCount} ; Camille vipPoints=${c?.userData?.vipPoints} establishmentCount=${c?.userData?.establishmentCount} badgeXp=${JSON.stringify(c?.userData?.badgeXp)}`);
  console.log("OK. Purge : node tool/demo/demo.mjs --purge --apply");
}

// ---------------------------------------------------------------- purge
// Découvre les documents du jeu. Chaque élément porte son contrôle `ok` (rejoué juste avant suppression).
async function discover() {
  const items = []; // { kind, label, ref?, ok?, del }
  const camille = await accountByEmail(ACCOUNTS.camille.email), hugo = await accountByEmail(ACCOUNTS.hugo.email);
  const uids = new Set([...APPOINT_UIDS, camille?.uid, hugo?.uid].filter(Boolean));
  const isDemoId = (id) => id.startsWith("demo-");
  const add = (kind, ref, ok) => items.push({ kind, label: ref.path, ref, ok, del: () => db.recursiveDelete(ref) });
  const byDemo = async (coll, ok) => { for (const s of (await db.collection(coll).where("demo", "==", true).get()).docs) if (ok(s.id, s.data())) add(coll, s.ref, ok); };

  for (const u of uids) for (const r of await db.collection(`users/${u}/reservations`).listDocuments()) add("reservations", r, () => true);
  for (const c of ["events", "promotions", "wines"]) await byDemo(c, (id, x) => isDemoId(id) && x.demo === true);
  { const s = await db.doc(`establishments/${EST_ID}`).get(); if (s.exists && s.data().demo === true) add("establishments", s.ref, (id, x) => x.demo === true); }
  await byDemo("posts", (id, x) => isDemoId(id) && x.demo === true);
  await byDemo("articles", (id, x) => isDemoId(id) && x.demo === true);
  await byDemo("tchat", (id, x) => x.demo === true && (x.participants ?? []).length > 0 && x.participants.every((p) => uids.has(p)));
  await byDemo("friendships", (id, x) => x.demo === true && (x.participants ?? []).every((p) => uids.has(p)));
  for (const u of uids) { const s = await db.doc(`users/${u}`).get(); if (s.exists && s.data().demo === true) add("users", s.ref, (id, x) => x.demo === true && uids.has(id)); else if (s.exists) console.warn(`AVERTISSEMENT : users/${u} sans demo:true, ignoré.`); }
  await byDemo("pseudos", (id, x) => x.demo === true && uids.has(x.uid));
  await byDemo("referral_codes", (id, x) => x.demo === true && uids.has(x.uid));
  if (hugo) { const s = await db.doc(`kyb/${hugo.uid}`).get(); if (s.exists && s.data().demo === true) add("kyb", s.ref, (id, x) => x.demo === true); }
  const seen = new Set();
  for (const u of uids) for (const s of (await db.collection("notifications").where("sendToIds", "array-contains", u).get()).docs) {
    const ids = s.data().sendToIds ?? [];
    if (!seen.has(s.id) && ids.length && ids.every((x) => uids.has(x))) { seen.add(s.id); add("notifications", s.ref, (id, x) => (x.sendToIds ?? []).every((y) => uids.has(y))); }
  }
  const ours = new Set(PHOTO_NAMES.map(storagePath)); // seuls les fichiers du jeu, pas tout le préfixe
  for (const file of (await admin.storage().bucket().getFiles({ prefix: "demo/" }))[0]) if (ours.has(file.name)) items.push({ kind: "storage", label: file.name, del: () => file.delete() });
  const rtdb = admin.database();
  const chatIds = items.filter((i) => i.kind === "tchat").map((i) => i.ref.id);
  if (camille && hugo) chatIds.push(pairId(camille.uid, hugo.uid));
  if (camille) chatIds.push(pairId(camille.uid, "demo-lea"));
  for (const id of new Set(chatIds)) if ((await rtdb.ref(`tchat/status/${id}`).get()).exists()) items.push({ kind: "rtdb", label: `tchat/status/${id}`, del: () => rtdb.ref(`tchat/status/${id}`).remove() });
  for (const [u, email] of [[camille, ACCOUNTS.camille.email], [hugo, ACCOUNTS.hugo.email]]) if (u && u.email === email) items.push({ kind: "auth", label: `Auth ${email}`, del: () => auth.deleteUser(u.uid) });
  return items;
}

async function purge() {
  const items = await discover();
  const kinds = {};
  for (const i of items) (kinds[i.kind] ??= []).push(i.label);
  console.log(`=== PURGE ${APPLY ? "" : "À BLANC "}— projet ${projectId} : ${items.length} éléments ===`);
  for (const [k, l] of Object.entries(kinds)) console.log(`${k.padEnd(16)} ${String(l.length).padStart(3)}  ${l.slice(0, 4).join(", ")}${l.length > 4 ? ", …" : ""}`);
  console.log("(les sous-collections des documents listés sont supprimées récursivement)");
  if (!APPLY) { console.log("Rien n'est supprimé. Ajouter --apply pour supprimer."); return; }
  const order = ["reservations", "events", "promotions", "wines", "establishments", "posts", "articles", "tchat", "friendships", "users", "pseudos", "referral_codes", "kyb", "notifications", "storage", "rtdb", "auth"];
  for (const kind of order) {
    for (const it of items.filter((i) => i.kind === kind)) {
      if (it.ref) { const s = await it.ref.get(); if (!s.exists) continue; if (!it.ok(it.ref.id, s.data())) { console.warn(`IGNORÉ (contrôle échoué) : ${it.label}`); continue; } }
      await it.del();
    }
    if (items.some((i) => i.kind === kind)) console.log(`supprimé : ${kind}`);
  }
  console.log("Seconde passe dans 20 s…");
  await sleep(20000);
  const rest = await discover();
  if (rest.length === 0) console.log("AUCUN RESTE");
  else { console.log(`RESTE ${rest.length} élément(s) :`); for (const r of rest) console.log(`  ${r.kind}: ${r.label}`); }
}

if (PURGE) await purge(); else await planOrApply();
process.exit(0); // la connexion temps réel garderait le processus ouvert
