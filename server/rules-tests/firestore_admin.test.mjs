// Accès administrateur (firestore.rules et storage.rules) : claim personnalisé `admin` strictement égal à true,
// posé par cms/scripts/set-admin.mjs. Sans ce claim, ou avec une autre valeur, aucun droit d'administration.
// Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { collection, deleteDoc, doc, getDoc, getDocs, setDoc, updateDoc } from "firebase/firestore";
import { getBytes, ref, uploadBytes } from "firebase/storage";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

// Comptes : vrai administrateur, puis des claims qui n'en font pas un.
const ADMIN = ["admin", { admin: true }];
const NOT_ADMIN = [
  ["sans claim", "client", {}],
  ["claim admin: false", "faux1", { admin: false }],
  ['claim admin: "true" (chaîne)', "faux2", { admin: "true" }],
  ["claim admin: 1", "faux3", { admin: 1 }],
  ["claim role: admin", "faux4", { role: "admin" }],
];
const image = () => new Uint8Array(8).fill(1);

before(async () => {
  env = await testEnv({ storage: true });
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/pro"), { id: "pro", userType: "pro", userData: { vipPoints: 0 } });
    await setDoc(doc(db, "kyb/pro"), { lastName: "Durand", firstName: "Léa", companyName: "Cave", identityDocPath: "kyb/pro/identity", kbisDocPath: "kyb/pro/kbis", license4DocPath: null, kybStatus: "PENDING", submittedAt: new Date() });
    await setDoc(doc(db, "establishments/est-pro"), { name: "Fiche", ownerUid: "pro", partner: false, createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "establishments/est-a-supprimer"), { name: "À supprimer", ownerUid: "pro" });
    await setDoc(doc(db, "kyb/pro-ok"), { kybStatus: "APPROVED", reviewedBy: "admin", reviewedAt: new Date() });
    await setDoc(doc(db, "establishments/est-ok"), { name: "Fiche validée", ownerUid: "pro-ok", partner: false, createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "articles/a1"), { title: "Article", body: "<p>Texte</p>" });
    await uploadBytes(ref(ctx.storage(), "kyb/pro/identity"), image(), { contentType: "application/pdf" });
    await uploadBytes(ref(ctx.storage(), "articles/existante.jpg"), image(), { contentType: "image/jpeg" });
  });
});

after(async () => {
  await env?.cleanup();
});

describe("administrateur (claim admin == true)", () => {
  const fs = () => c.fs(...ADMIN);
  const st = () => c.st(...ADMIN);

  test("liste et lit les dossiers KYB", async () => {
    await assertSucceeds(getDocs(collection(fs(), "kyb")));
    await assertSucceeds(getDoc(doc(fs(), "kyb/pro")));
  });
  test("crée une fiche partenaire, modifie toute fiche, en supprime une", async () => {
    await assertSucceeds(setDoc(doc(fs(), "establishments/partenaire"), { name: "Partenaire", partner: true, visible: true }));
    await assertSucceeds(updateDoc(doc(fs(), "establishments/est-pro"), { partner: true }));
    await assertSucceeds(deleteDoc(doc(fs(), "establishments/est-a-supprimer")));
  });
  test("écrit les articles du blog", async () => {
    await assertSucceeds(setDoc(doc(fs(), "articles/a2"), { title: "Nouvel article" }));
    await assertSucceeds(updateDoc(doc(fs(), "articles/a1"), { title: "Renommé" }));
    await assertSucceeds(deleteDoc(doc(fs(), "articles/a2")));
  });
  test("crée un évènement payant en points pour une fiche partenaire", async () => {
    await assertSucceeds(setDoc(doc(fs(), "events/gala"), { title: "Gala", establishmentId: "partenaire", partner: true, free: false, vipCost: 50, registeredCount: 0 }));
  });
  test("Storage : lit une pièce KYB, envoie une image d'article", async () => {
    await assertSucceeds(getBytes(ref(st(), "kyb/pro/identity")));
    await assertSucceeds(uploadBytes(ref(st(), "articles/couverture.jpg"), image(), { contentType: "image/jpeg" }));
  });
  test("aucun privilège sur ce que seul le serveur écrit", async () => {
    await assertFails(setDoc(doc(fs(), "app_config/metadata"), { appName: "x" }));
    await assertFails(setDoc(doc(fs(), "users/pro/rewards/r1"), { points: 100 }));
    await assertFails(setDoc(doc(fs(), "deleted_users/x"), { a: 1 }));
    await assertFails(setDoc(doc(fs(), "rate_limits/x"), { a: 1 }));
  });
});

for (const [label, uid, claims] of NOT_ADMIN) {
  describe(`pas administrateur : ${label}`, () => {
    const fs = () => c.fs(uid, claims);
    const st = () => c.st(uid, claims);

    test("ne liste ni ne lit les dossiers KYB d'autrui", async () => {
      await assertFails(getDocs(collection(fs(), "kyb")));
      await assertFails(getDoc(doc(fs(), "kyb/pro")));
    });
    test("ne crée, ne modifie ni ne supprime une fiche qui n'est pas la sienne", async () => {
      await assertFails(setDoc(doc(fs(), "establishments", `p-${uid}`), { name: "Partenaire", partner: true }));
      await assertFails(updateDoc(doc(fs(), "establishments/est-pro"), { partner: true }));
      await assertFails(deleteDoc(doc(fs(), "establishments/est-pro")));
    });
    test("n'écrit pas d'article", async () => {
      await assertFails(setDoc(doc(fs(), "articles", `a-${uid}`), { title: "x" }));
      await assertFails(updateDoc(doc(fs(), "articles/a1"), { title: "x" }));
      await assertFails(deleteDoc(doc(fs(), "articles/a1")));
    });
    test("ne crée pas d'évènement payant", async () => {
      await assertFails(setDoc(doc(fs(), "events", `gala-${uid}`), { title: "Gala", establishmentId: "est-pro", free: false, vipCost: 50, registeredCount: 0 }));
    });
    test("Storage : ne lit pas une pièce KYB, n'envoie pas d'image d'article", async () => {
      await assertFails(getBytes(ref(st(), "kyb/pro/identity")));
      await assertFails(uploadBytes(ref(st(), `articles/${uid}.jpg`), image(), { contentType: "image/jpeg" }));
      await assertFails(getBytes(ref(st(), "articles/existante.jpg")));
    });
  });
}

describe("le propriétaire d'une fiche (dossier KYB validé) n'est pas administrateur", () => {
  test("il modifie la description de sa fiche", async () => {
    await assertSucceeds(updateDoc(doc(c.fs("pro-ok"), "establishments/est-ok"), { description: "Cave et bar à vins" }));
  });
  test("il ne la passe pas en partenaire, n'en change pas le propriétaire, ne la supprime pas", async () => {
    await assertFails(updateDoc(doc(c.fs("pro-ok"), "establishments/est-ok"), { partner: true }));
    await assertFails(updateDoc(doc(c.fs("pro-ok"), "establishments/est-ok"), { ownerUid: "autre" }));
    await assertFails(deleteDoc(doc(c.fs("pro-ok"), "establishments/est-ok")));
  });
});

describe("lecture publique du blog", () => {
  test("un article se lit sans connexion", async () => {
    await assertSucceeds(getDoc(doc(c.fs(null), "articles/a1")));
  });
});
