// Vérification KYB des pros (firestore.rules et storage.rules) : dossier `kyb/{uid}`, pièces Storage `kyb/{uid}/…`, et
// écritures métier d'un pro (fiche, carte, vins, évènements, promotions, images), permises une fois le dossier validé.
// Comptes : pro validé, pro sans dossier, pro en attente, pro refusé, client, administrateur, sans connexion.
// Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import {
  arrayUnion, collection, deleteDoc, doc, getDoc, getDocs, increment, serverTimestamp, setDoc, updateDoc, writeBatch,
} from "firebase/firestore";
import { deleteObject, getBytes, listAll, ref, uploadBytes } from "firebase/storage";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

const USERS = {
  admin: { type: "client" },
  ok: { type: "pro", kyb: "APPROVED", est: "est-ok" },
  none: { type: "pro", est: "est-none" },
  pending: { type: "pro", kyb: "PENDING", est: "est-pending" },
  rej: { type: "pro", kyb: "REJECTED" },
  review: { type: "pro", kyb: "PENDING" },
  new: { type: "pro" },
  claimer: { type: "pro" },
  claimer2: { type: "pro" },
  claimer3: { type: "pro" },
  client: { type: "client" },
};
const ADMIN = { admin: true };
const kybDoc = (uid, status) => ({
  lastName: "Test", firstName: uid, companyName: `Société ${uid}`,
  identityDocPath: `kyb/${uid}/identity`, kbisDocPath: `kyb/${uid}/kbis`, license4DocPath: null,
  kybStatus: status, submittedAt: new Date(),
  ...(status === "REJECTED" ? { rejectionReason: "KBIS illisible", reviewedAt: new Date(), reviewedBy: "admin" } : {}),
  ...(status === "APPROVED" ? { rejectionReason: null, reviewedAt: new Date(), reviewedBy: "admin" } : {}),
});
const image = (size = 3) => new Uint8Array(size);
const jpeg = { contentType: "image/jpeg" };

before(async () => {
  env = await testEnv({ storage: true });
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore(), st = ctx.storage();
    for (const [uid, u] of Object.entries(USERS)) {
      await setDoc(doc(db, "users", uid), { id: uid, userType: u.type, firstname: uid, lastname: "Test", userData: { vipPoints: 0 } });
      if (u.kyb) await setDoc(doc(db, "kyb", uid), kybDoc(uid, u.kyb));
    }
    for (const who of ["ok", "none", "pending"]) {
      const est = USERS[who].est;
      await setDoc(doc(db, "establishments", est), { name: `Fiche ${who}`, ownerUid: who, rating: 4.2, reviewsCount: 1, createdAt: new Date(), updatedAt: new Date() });
      await setDoc(doc(db, "establishments", est, "wineList", "entry"), { name: "Vin", rank: 0, createdAt: new Date(), updatedAt: new Date() });
      for (const id of [`evt-${who}`, `evt-del-${who}`]) {
        await setDoc(doc(db, "events", id), { title: "Soirée", establishmentId: est, free: true, vipCost: 0, registeredCount: 0, capacity: 10, createdAt: new Date() });
      }
      for (const id of [`promo-${who}`, `promo-del-${who}`]) await setDoc(doc(db, "promotions", id), { title: "Promo", establishmentId: est });
      for (const folder of ["establishments", "events", "promotions", "wines"]) await uploadBytes(ref(st, `${folder}/${est}/existing.jpg`), image(), jpeg);
    }
    // Fiches pour « Récupérer mon établissement » : une sans propriétaire (champ absent), une dont `ownerUid` est nul.
    await setDoc(doc(db, "establishments", "est-free"), { name: "Fiche libre", rating: 0, reviewsCount: 0, createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "establishments", "est-null"), { name: "Fiche nulle", ownerUid: null, rating: 0, reviewsCount: 0, createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "wines/wine"), { name: "Vin du catalogue", establishmentIds: [], searchCount: 0, createdAt: new Date() });
    await setDoc(doc(db, "events/evt-join"), { title: "Ouvert", establishmentId: "est-ok", free: true, vipCost: 0, registeredCount: 0, capacity: 10, createdAt: new Date() });
    await uploadBytes(ref(st, "kyb/pending/identity"), new TextEncoder().encode("%PDF-1.4 factice"), { contentType: "application/pdf" });
    await uploadBytes(ref(st, "establishments/est-none/still.jpg"), image(1), jpeg);
  });
});

after(async () => {
  await env?.cleanup();
});

const fs = (uid) => c.fs(uid, uid === "admin" ? ADMIN : undefined);
const st = (uid) => c.st(uid, uid === "admin" ? ADMIN : undefined);
const kybOf = (uid, of = uid) => doc(fs(uid), "kyb", of);
const submission = (uid, extra = {}) => ({
  lastName: "Durand", firstName: "Léa", companyName: "Cave Durand SARL",
  identityDocPath: `kyb/${uid}/identity`, kbisDocPath: `kyb/${uid}/kbis`, license4DocPath: null,
  kybStatus: "PENDING", submittedAt: serverTimestamp(), postalCode: "75003", ...extra,
});

describe("dossier KYB : création par le titulaire", () => {
  for (const [label, data] of [
    ["création APPROVED par le pro", submission("new", { kybStatus: "APPROVED" })],
    ["création REJECTED par le pro", submission("new", { kybStatus: "REJECTED" })],
    ["création avec la pièce d'un autre compte", submission("new", { identityDocPath: "kyb/ok/identity" })],
    ["création avec un chemin de licence forgé", submission("new", { license4DocPath: "kyb/new/autre" })],
    ["création sans KBIS", submission("new", { kbisDocPath: null })],
    ["création avec rejectionReason", submission("new", { rejectionReason: null })],
    ["création avec reviewedBy", submission("new", { reviewedBy: "new" })],
    ["création avec migrated", submission("new", { migrated: true })],
    ["création sans code postal", submission("new", { postalCode: null })],
    ["création hors zone ouverte (Bretagne)", submission("new", { postalCode: "35000" })],
    ["création avec un code postal mal formé", submission("new", { postalCode: "7500" })],
    ["création avec un nom vide", submission("new", { lastName: "   " })],
    ["création sans raison sociale", submission("new", { companyName: "" })],
    ["création avec une date choisie par le client", submission("new", { submittedAt: new Date() })],
  ]) {
    test(`${label} : refusé`, async () => {
      await assertFails(setDoc(kybOf("new"), data));
    });
  }
  test("création du dossier d'un autre compte : refusé", async () => {
    await assertFails(setDoc(kybOf("new", "someone"), submission("someone")));
  });
  test("création sans connexion : refusé", async () => {
    await assertFails(setDoc(doc(c.fs(null), "kyb", "new"), submission("new")));
  });
  test("création PENDING valide (licence absente)", async () => {
    await assertSucceeds(setDoc(kybOf("new"), submission("new")));
  });
  for (const [label, claim] of [
    ["fiche déjà rattachée à un autre compte", "est-ok"],
    ["fiche inexistante", "est-fantome"],
    ["identifiant avec un « / »", "establishments/est-free"],
    ["identifiant vide", ""],
    ["identifiant qui n'est pas une chaîne", 42],
    ["identifiant de plus de 128 caractères", "x".repeat(129)],
  ]) {
    test(`création avec une demande de récupération (${label}) : refusé`, async () => {
      await assertFails(setDoc(kybOf("claimer"), submission("claimer", { claimEstablishmentId: claim })));
    });
  }
  test("création avec un résultat de rattachement écrit par le pro : refusé", async () => {
    await assertFails(setDoc(kybOf("claimer"), submission("claimer", { claimEstablishmentId: "est-free", claimResult: "OK" })));
  });
  test("création avec une demande de récupération d'une fiche sans propriétaire (champ absent ou nul)", async () => {
    await assertSucceeds(setDoc(kybOf("claimer"), submission("claimer", { claimEstablishmentId: "est-free" })));
    await assertSucceeds(setDoc(kybOf("claimer2"), submission("claimer2", { claimEstablishmentId: "est-null" })));
  });
  test("la demande de récupération ne rattache rien : la fiche reste sans propriétaire", async () => {
    const d = (await assertSucceeds(getDoc(doc(fs("claimer"), "establishments", "est-free")))).data();
    if (d.ownerUid != null) throw new Error("fiche rattachée sans validation");
  });
  test("une demande de récupération null ou absente reste valide", async () => {
    await assertSucceeds(setDoc(kybOf("claimer3"), submission("claimer3", { claimEstablishmentId: null })));
  });
  test("PENDING : ni nouvelle soumission, ni validation, ni suppression par le titulaire", async () => {
    await assertFails(updateDoc(kybOf("new"), submission("new", { companyName: "Autre" })));
    await assertFails(updateDoc(kybOf("new"), { kybStatus: "APPROVED" }));
    await assertFails(deleteDoc(kybOf("new")));
  });
});

describe("dossier refusé : nouvelle soumission", () => {
  test("REJECTED → APPROVED par le titulaire : refusé", async () => {
    await assertFails(updateDoc(kybOf("rej"), { kybStatus: "APPROVED" }));
  });
  test("REJECTED → PENDING en effaçant le motif ou en touchant à reviewedBy : refusé", async () => {
    await assertFails(updateDoc(kybOf("rej"), submission("rej", { rejectionReason: null })));
    await assertFails(updateDoc(kybOf("rej"), submission("rej", { reviewedBy: "rej" })));
  });
  test("REJECTED → PENDING avec un chemin d'un autre compte : refusé", async () => {
    await assertFails(updateDoc(kybOf("rej"), submission("rej", { kbisDocPath: "kyb/ok/kbis" })));
  });
  test("REJECTED → PENDING valide (avec licence)", async () => {
    await assertSucceeds(updateDoc(kybOf("rej"), submission("rej", { license4DocPath: "kyb/rej/license4" })));
  });
  test("le motif est conservé après la nouvelle soumission (lu par l'administrateur)", async () => {
    const d = (await assertSucceeds(getDoc(kybOf("admin", "rej")))).data();
    if (d.kybStatus !== "PENDING" || d.rejectionReason !== "KBIS illisible") throw new Error(`état inattendu ${d.kybStatus} / ${d.rejectionReason}`);
  });
});

describe("dossier KYB : lectures", () => {
  test("le pro lit son dossier ; un pro sans dossier lit le sien (absent)", async () => {
    await assertSucceeds(getDoc(kybOf("ok")));
    await assertSucceeds(getDoc(kybOf("none")));
  });
  test("ni un autre pro, ni un client, ni sans connexion", async () => {
    await assertFails(getDoc(kybOf("ok", "pending")));
    await assertFails(getDoc(kybOf("client", "rej")));
    await assertFails(getDoc(doc(c.fs(null), "kyb", "ok")));
  });
  test("un pro ne liste pas les dossiers", async () => {
    await assertFails(getDocs(collection(fs("ok"), "kyb")));
  });
  test("l'administrateur lit et liste les dossiers", async () => {
    await assertSucceeds(getDoc(kybOf("admin", "pending")));
    await assertSucceeds(getDocs(collection(fs("admin"), "kyb")));
  });
});

describe("décision de l'administrateur", () => {
  const decision = (status, reason, extra = {}) => ({ kybStatus: status, rejectionReason: reason, reviewedAt: serverTimestamp(), reviewedBy: "admin", ...extra });
  const rv = () => kybOf("admin", "review");
  for (const [label, data] of [
    ["refus sans motif", decision("REJECTED", null)],
    ["refus avec un motif blanc", decision("REJECTED", "   ")],
    ["refus avec un motif de plus de 1000 caractères", decision("REJECTED", "x".repeat(1001))],
    ["décision signée d'un autre uid", decision("REJECTED", "Pièce floue", { reviewedBy: "someone" })],
    ["décision datée par le client", decision("REJECTED", "Pièce floue", { reviewedAt: new Date() })],
    ["décision qui modifie aussi le nom", decision("REJECTED", "Pièce floue", { lastName: "Autre" })],
    ["statut inconnu", decision("VALIDATED", null)],
  ]) {
    test(`${label} : refusé`, async () => {
      await assertFails(updateDoc(rv(), data));
    });
  }
  test("un pro ou un client n'applique pas de décision", async () => {
    await assertFails(updateDoc(kybOf("review"), { kybStatus: "APPROVED", rejectionReason: null, reviewedAt: serverTimestamp(), reviewedBy: "review" }));
    await assertFails(updateDoc(kybOf("client", "review"), { kybStatus: "APPROVED", rejectionReason: null, reviewedAt: serverTimestamp(), reviewedBy: "client" }));
  });
  test("refus avec motif", async () => {
    await assertSucceeds(updateDoc(rv(), decision("REJECTED", "Pièce d'identité floue")));
  });
  test("acceptation qui garde le motif : refusé", async () => {
    await assertFails(updateDoc(rv(), { kybStatus: "APPROVED", reviewedAt: serverTimestamp(), reviewedBy: "admin" }));
  });
  test("acceptation (motif effacé)", async () => {
    await assertSucceeds(updateDoc(rv(), decision("APPROVED", null)));
  });
  test("l'administrateur ne crée ni ne supprime de dossier", async () => {
    await assertFails(setDoc(kybOf("admin", "someone"), submission("someone")));
    await assertFails(deleteDoc(rv()));
  });
});

describe("Storage : pièces KYB", () => {
  const file = (uid, name, of = uid) => ref(st(uid), `kyb/${of}/${name}`);
  test("le titulaire envoie sa pièce d'identité (PNG), son KBIS (PDF), sa licence (JPEG), et les remplace", async () => {
    await assertSucceeds(uploadBytes(file("new", "identity"), image(), { contentType: "image/png" }));
    await assertSucceeds(uploadBytes(file("new", "kbis"), image(), { contentType: "application/pdf" }));
    await assertSucceeds(uploadBytes(file("new", "license4"), image(), { contentType: "image/jpeg" }));
    await assertSucceeds(uploadBytes(file("new", "identity"), image(5), { contentType: "application/pdf" }));
  });
  test("type non autorisé (texte, HEIC) : refusé", async () => {
    await assertFails(uploadBytes(file("new", "identity"), image(), { contentType: "text/plain" }));
    await assertFails(uploadBytes(file("new", "identity"), image(), { contentType: "image/heic" }));
  });
  test("fichier de plus de 15 Mo : refusé", async () => {
    await assertFails(uploadBytes(file("new", "kbis"), image(15 * 1024 * 1024 + 1), { contentType: "application/pdf" }));
  });
  test("nom de fichier hors liste : refusé", async () => {
    await assertFails(uploadBytes(file("new", "selfie"), image(), { contentType: "image/png" }));
  });
  test("envoi dans le dossier d'un autre compte, ou sans connexion : refusé", async () => {
    await assertFails(uploadBytes(file("new", "identity", "ok"), image(), { contentType: "image/png" }));
    await assertFails(uploadBytes(ref(c.st(null), "kyb/new/identity"), image(), { contentType: "image/png" }));
  });
  test("le titulaire ne relit, ne liste ni ne supprime ses pièces", async () => {
    await assertFails(getBytes(file("new", "identity")));
    await assertFails(listAll(ref(st("new"), "kyb/new")));
    await assertFails(deleteObject(file("new", "identity")));
  });
  test("ni un client ni un autre pro ne lisent une pièce", async () => {
    await assertFails(getBytes(file("client", "identity", "pending")));
    await assertFails(getBytes(file("ok", "identity", "pending")));
  });
  test("l'administrateur lit une pièce, sans la supprimer", async () => {
    await assertSucceeds(getBytes(file("admin", "identity", "pending")));
    await assertFails(deleteObject(file("admin", "identity", "pending")));
  });
});

describe("écritures métier : pro validé accepté, pro sans dossier ou en attente refusé", () => {
  for (const [state, who, allowed] of [["validé", "ok", true], ["sans dossier", "none", false], ["en attente", "pending", false]]) {
    const est = `est-${who}`;
    const expect = (p) => (allowed ? assertSucceeds(p) : assertFails(p));
    const t = (label, fn) => test(`${label} (pro ${state}) : ${allowed ? "accepté" : "refusé"}`, fn);
    t("création de fiche", () => expect(setDoc(doc(fs(who), "establishments", `est-new-${who}`), { name: "Nouvelle", ownerUid: who, createdAt: serverTimestamp(), updatedAt: serverTimestamp() })));
    t("modification de sa fiche", () => expect(updateDoc(doc(fs(who), "establishments", est), { description: "Mise à jour", updatedAt: serverTimestamp() })));
    t("ajout à la carte", () => expect(setDoc(doc(fs(who), "establishments", est, "wineList", "new"), { name: "Vin", rank: 1, createdAt: serverTimestamp(), updatedAt: serverTimestamp() })));
    t("modification de la carte", () => expect(updateDoc(doc(fs(who), "establishments", est, "wineList", "entry"), { rank: 2, updatedAt: serverTimestamp() })));
    t("retrait de la carte", () => expect(deleteDoc(doc(fs(who), "establishments", est, "wineList", "entry"))));
    t("création de vin", () => expect(setDoc(doc(fs(who), "wines", `wine-new-${who}`), { name: "Inconnu", establishmentIds: [est], createdAt: serverTimestamp() })));
    t("vin ajouté à sa carte (establishmentIds)", () => expect(updateDoc(doc(fs(who), "wines", "wine"), { establishmentIds: arrayUnion(est) })));
    t("création d'évènement", () => expect(setDoc(doc(fs(who), "events", `evt-new-${who}`), { title: "Atelier", establishmentId: est, free: true, vipCost: 0, registeredCount: 0, createdAt: serverTimestamp() })));
    t("modification d'évènement", () => expect(updateDoc(doc(fs(who), "events", `evt-${who}`), { title: "Renommé", updatedAt: serverTimestamp() })));
    t("suppression d'évènement", () => expect(deleteDoc(doc(fs(who), "events", `evt-del-${who}`))));
    t("création de promotion", () => expect(setDoc(doc(fs(who), "promotions", `promo-new-${who}`), { title: "-10 %", establishmentId: est, createdAt: serverTimestamp() })));
    t("modification de promotion", () => expect(updateDoc(doc(fs(who), "promotions", `promo-${who}`), { title: "-20 %", updatedAt: serverTimestamp() })));
    t("suppression de promotion", () => expect(deleteDoc(doc(fs(who), "promotions", `promo-del-${who}`))));
    for (const folder of ["establishments", "events", "promotions", "wines"]) {
      t(`image ${folder} envoyée`, () => expect(uploadBytes(ref(st(who), `${folder}/${est}/new.jpg`), image(), jpeg)));
      t(`image ${folder} supprimée`, () => expect(deleteObject(ref(st(who), `${folder}/${est}/existing.jpg`))));
    }
  }
  test("le pro sans dossier lit encore l'image de sa fiche", async () => {
    await assertSucceeds(getBytes(ref(st("none"), "establishments/est-none/still.jpg")));
  });
  test("le pro validé n'écrit pas sur la fiche d'un autre", async () => {
    await assertFails(updateDoc(doc(fs("ok"), "establishments", "est-none"), { description: "x", updatedAt: serverTimestamp() }));
    await assertFails(uploadBytes(ref(st("ok"), "establishments/est-none/intrus.jpg"), image(), jpeg));
  });
  test("image d'une fiche : type autre qu'une image refusé", async () => {
    await assertFails(uploadBytes(ref(st("ok"), "establishments/est-ok/doc.pdf"), image(), { contentType: "application/pdf" }));
  });
});

describe("écritures d'autres comptes sur le catalogue", () => {
  test("un client n'écrit pas la moyenne d'une fiche (calculée par le serveur)", async () => {
    await assertFails(updateDoc(doc(fs("client"), "establishments", "est-ok"), { rating: 4.6, reviewsCount: 2 }));
  });
  test("un client s'inscrit à un évènement (réservation et compteur dans la même écriture)", async () => {
    const b = writeBatch(fs("client"));
    b.set(doc(fs("client"), "users", "client", "reservations", "evt-join"), { eventId: "evt-join", vipCost: 0, createdAt: serverTimestamp() });
    b.update(doc(fs("client"), "events", "evt-join"), { registeredCount: increment(1) });
    await assertSucceeds(b.commit());
  });
  test("compteur d'inscrits sans réservation : refusé", async () => {
    await assertFails(updateDoc(doc(fs("ok"), "events", "evt-join"), { registeredCount: increment(1) }));
  });
  test("un client compte une recherche de vin (searchCount +1)", async () => {
    await assertSucceeds(updateDoc(doc(fs("client"), "wines", "wine"), { searchCount: increment(1) }));
  });
  test("un client ne modifie pas establishmentIds, ni searchCount de plus de 1", async () => {
    await assertFails(updateDoc(doc(fs("client"), "wines", "wine"), { establishmentIds: arrayUnion("est-none") }));
    await assertFails(updateDoc(doc(fs("client"), "wines", "wine"), { searchCount: increment(5) }));
  });
  for (const path of ["establishments/est-none", "establishments/est-none/wineList/entry", "events/evt-none", "promotions/promo-none", "wines/wine"]) {
    test(`lecture publique sans connexion de ${path}`, async () => {
      await assertSucceeds(getDoc(doc(c.fs(null), path)));
    });
  }
});

describe("administrateur : back-office", () => {
  test("il modifie la fiche d'un pro sans dossier, crée une fiche et un évènement payant", async () => {
    await assertSucceeds(updateDoc(doc(fs("admin"), "establishments", "est-none"), { partner: true, updatedAt: serverTimestamp() }));
    await assertSucceeds(setDoc(doc(fs("admin"), "establishments", "est-new-admin"), { name: "Partenaire", partner: true }));
    await assertSucceeds(setDoc(doc(fs("admin"), "events", "evt-new-admin"), { title: "Gala", establishmentId: "est-none", free: false, vipCost: 50, registeredCount: 0 }));
  });
  test("il envoie une image de fiche et une couverture d'évènement", async () => {
    await assertSucceeds(uploadBytes(ref(st("admin"), "establishments/est-none/admin.jpg"), image(), jpeg));
    await assertSucceeds(uploadBytes(ref(st("admin"), "events/evt-new-admin/cover.jpg"), image(), jpeg));
  });
});

describe("carte des vins importée par l'administrateur", () => {
  // Champs exacts de la vue d'import du back-office (cms/src/collections/wine_list_import.tsx).
  const impWine = (estId, extra = {}) => ({ name: "Vin importé", region: "Bordeaux, France", appellation: "", country: "FR", establishmentIds: [estId], createdAt: serverTimestamp(), ...extra });
  const impEntry = (wineId, rank, extra = {}) => ({ name: "Vin importé", region: "Bordeaux, France", appellation: "", country: "FR", glassPrice: 6.5, bottlePrice: null, wineId, rank, createdAt: serverTimestamp(), updatedAt: serverTimestamp(), ...extra });
  test("10 vins et 10 entrées en un lot sur la fiche d'un pro sans dossier", async () => {
    const b = writeBatch(fs("admin"));
    for (let i = 0; i < 10; i++) {
      b.set(doc(fs("admin"), "wines", `wine-imp-${i}`), impWine("est-none"));
      b.set(doc(fs("admin"), "establishments", "est-none", "wineList", `imp-${i}`), impEntry(`wine-imp-${i}`, i + 1));
    }
    await assertSucceeds(b.commit());
  });
  test("une entrée sur la fiche du pro validé, que le pro modifie ensuite", async () => {
    const b = writeBatch(fs("admin"));
    b.set(doc(fs("admin"), "wines", "wine-imp-ok"), impWine("est-ok"));
    b.set(doc(fs("admin"), "establishments", "est-ok", "wineList", "imp-ok"), impEntry("wine-imp-ok", 1));
    await assertSucceeds(b.commit());
    await assertSucceeds(updateDoc(doc(fs("ok"), "establishments", "est-ok", "wineList", "imp-ok"), { name: "Renommé", glassPrice: 7, updatedAt: serverTimestamp() }));
  });
  test("vin pour deux fiches, pour une fiche inexistante, ou avec un champ en plus : refusé", async () => {
    await assertFails(setDoc(doc(fs("admin"), "wines", "wine-imp-two"), impWine("est-none", { establishmentIds: ["est-none", "est-ok"] })));
    await assertFails(setDoc(doc(fs("admin"), "wines", "wine-imp-absent"), impWine("est-absente")));
    await assertFails(setDoc(doc(fs("admin"), "wines", "wine-imp-extra"), impWine("est-none", { searchCount: 0 })));
  });
  test("entrée de carte avec un champ en plus : refusé", async () => {
    await assertFails(setDoc(doc(fs("admin"), "establishments", "est-none", "wineList", "imp-extra"), impEntry("wine-imp-0", 20, { premium: true })));
  });
  test("le pro validé ne crée ni entrée ni vin pour la fiche d'un autre", async () => {
    await assertFails(setDoc(doc(fs("ok"), "establishments", "est-none", "wineList", "imp-ok-none"), impEntry("wine-imp-0", 30)));
    await assertFails(setDoc(doc(fs("ok"), "wines", "wine-imp-ok-none"), impWine("est-none")));
  });
  test("un client ne crée pas d'entrée de carte", async () => {
    await assertFails(setDoc(doc(fs("client"), "establishments", "est-ok", "wineList", "imp-cl"), impEntry("wine-imp-ok", 40)));
  });
});

describe("proWaitlist : pré-inscription d'un pro hors zone ouverte", () => {
  const waitRef = (uid, of = uid) => doc(fs(uid), "proWaitlist", of);
  const entry = (extra = {}) => ({ email: "pro@example.com", establishmentName: "Le Phare", postalCode: "35000", city: "Rennes", createdAt: serverTimestamp(), ...extra });

  test("pro hors zone (Bretagne) : pré-inscription acceptée, puis remplaçable", async () => {
    await assertSucceeds(setDoc(waitRef("new"), entry()));
    await assertSucceeds(setDoc(waitRef("new"), entry({ postalCode: "29200", city: "Brest" })));
  });
  test("ville facultative", async () => {
    const { city, ...sans } = entry();
    await assertSucceeds(setDoc(waitRef("none"), sans));
  });
  for (const [label, data] of [
    ["code postal d'une zone ouverte (Paris)", entry({ postalCode: "75003" })],
    ["code postal mal formé", entry({ postalCode: "3500" })],
    ["e-mail invalide", entry({ email: "pas un mail" })],
    ["nom d'établissement vide", entry({ establishmentName: "  " })],
    ["champ en plus", entry({ approved: true })],
    ["date choisie par le client", entry({ createdAt: new Date() })],
    ["sans e-mail", (({ email, ...r }) => r)(entry())],
  ]) {
    test(`${label} : refusé`, async () => {
      await assertFails(setDoc(waitRef("pending"), data));
    });
  }
  test("document d'un autre compte, sans connexion : refusé", async () => {
    await assertFails(setDoc(waitRef("new", "someone"), entry()));
    await assertFails(setDoc(doc(c.fs(null), "proWaitlist", "new"), entry()));
  });
  test("lecture : le titulaire et l'administrateur, pas un autre compte ; liste réservée à l'administrateur", async () => {
    await assertSucceeds(getDoc(waitRef("new")));
    await assertSucceeds(getDoc(waitRef("admin", "new")));
    await assertFails(getDoc(waitRef("client", "new")));
    await assertSucceeds(getDocs(collection(fs("admin"), "proWaitlist")));
    await assertFails(getDocs(collection(fs("new"), "proWaitlist")));
  });
  test("suppression : l'administrateur seulement (back-office), ni le titulaire ni un autre compte", async () => {
    await assertFails(deleteDoc(waitRef("new")));
    await assertFails(deleteDoc(waitRef("client", "new")));
    await assertSucceeds(deleteDoc(waitRef("admin", "new")));
  });
});
