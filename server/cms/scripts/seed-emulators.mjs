#!/usr/bin/env node
// Alimente les ÉMULATEURS Firebase (projet demo-wineshare) pour essayer le back-office sans toucher à la production :
// cinq comptes (administrateur, trois pros, client) et les données du seed (fiches, évènements, articles, comptes, publications),
// plus les dossiers KYB : pro@ validé (repris), pro2@ en attente avec trois pièces FACTICES, pro3@ sans dossier.
//
//   npm run emulators          # dans un terminal (Java requis)
//   npm run seed:emulators     # dans un autre
//   npm run dev:emulators      # puis http://localhost:5174, admin@wineshare.test / Admin123$
//
// Les adresses des émulateurs sont fixées ici : le script ne peut JAMAIS écrire ailleurs.
process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8080";
process.env.FIREBASE_AUTH_EMULATOR_HOST = "127.0.0.1:9099";
process.env.FIREBASE_STORAGE_EMULATOR_HOST = "127.0.0.1:9199";
process.env.GCLOUD_PROJECT = "demo-wineshare";

import { createRequire } from "node:module";

const admin = createRequire(new URL("../../functions/package.json", import.meta.url))("firebase-admin");
const { establishments, events, articles, users, posts } = await import("../../tool/seed/data.mjs");

admin.initializeApp({ projectId: "demo-wineshare" });
const db = admin.firestore();
const auth = admin.auth();

const accounts = [
    { uid: "admin-uid", email: "admin@wineshare.test", password: "Admin123$", type: "client", first: "Ada", last: "Admin", claims: { admin: true } },
    { uid: "pro-uid", email: "pro@wineshare.test", password: "Tes123$", type: "pro", first: "Paul", last: "Pro" },
    { uid: "pro2-uid", email: "pro2@wineshare.test", password: "Tes123$", type: "pro", first: "Pia", last: "Attente" },
    { uid: "pro3-uid", email: "pro3@wineshare.test", password: "Tes123$", type: "pro", first: "Noé", last: "Nouveau" },
    { uid: "client-uid", email: "client@wineshare.test", password: "Tes123$", type: "client", first: "Clara", last: "Client" },
];
for (const a of accounts) {
    try { await auth.deleteUser(a.uid); } catch { /* absent : normal au premier lancement */ }
    await auth.createUser({ uid: a.uid, email: a.email, password: a.password, emailVerified: true });
    if (a.claims) await auth.setCustomUserClaims(a.uid, a.claims);
    await db.doc(`users/${a.uid}`).set({ id: a.uid, email: a.email, firstname: a.first, lastname: a.last, userType: a.type, createdAt: new Date(), userData: { postCount: 0, vipPoints: 0 } });
}

const put = async (collection, rows, extra = () => ({})) => {
    for (const { id, ...data } of rows) await db.doc(`${collection}/${id}`).set({ ...data, ...extra(id, data) });
};
await put("establishments", establishments, (id, d) => ({ ownerUid: id === "le-barav" ? "pro-uid" : null, nameNormalized: d.name.toLowerCase(), createdAt: new Date(), updatedAt: new Date() }));
await put("events", events);
await put("articles", articles);
await put("users", users);
await put("posts", posts.slice(0, 6));

// Dossiers KYB (spec KYB interne). pro@ : repris comme le ferait kyb-backfill.mjs (il possède le-barav). pro2@ : en attente, pièces
// factices générées ici (un PDF minimal, un PNG 1×1), jamais de vraie pièce. pro3@ : aucun dossier (formulaire de l'app pro).
const kybDecision = { rejectionReason: null, reviewedAt: new Date(), reviewedBy: "reprise" };
await db.doc("kyb/pro-uid").set({ lastName: "Pro", firstName: "Paul", companyName: "Le Barav", identityDocPath: null, kbisDocPath: null, license4DocPath: null, kybStatus: "APPROVED", submittedAt: null, migrated: true, ...kybDecision });
await db.doc("kyb/pro3-uid").delete();
const bucket = admin.storage().bucket("demo-wineshare.appspot.com");
const pdf = Buffer.from("%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 100]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n");
const png = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==", "base64");
for (const [name, data, contentType] of [["identity", png, "image/png"], ["kbis", pdf, "application/pdf"], ["license4", pdf, "application/pdf"]]) {
    await bucket.file(`kyb/pro2-uid/${name}`).save(data, { contentType });
}
await db.doc("kyb/pro2-uid").set({
    lastName: "Attente", firstName: "Pia", companyName: "La Cave Factice SARL",
    identityDocPath: "kyb/pro2-uid/identity", kbisDocPath: "kyb/pro2-uid/kbis", license4DocPath: "kyb/pro2-uid/license4",
    kybStatus: "PENDING", submittedAt: new Date(),
});

console.log("Émulateurs alimentés. Connexion : admin@wineshare.test / Admin123$ (administrateur), pro@wineshare.test / Tes123$ (refusé au CMS, KYB validé),");
console.log("pro2@wineshare.test (dossier KYB en attente, pièces factices) et pro3@wineshare.test (sans dossier), mot de passe Tes123$.");
