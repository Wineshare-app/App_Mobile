// Règles des évènements (firestore.rules) : prix payé sur place (paidOnSite / onSitePrice), lien d'inscription
// (registrationUrl), écritures du propriétaire de la fiche et de l'administrateur. Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { doc, serverTimestamp, setDoc, updateDoc } from "firebase/firestore";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

before(async () => {
  env = await testEnv();
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/owner"), { id: "owner", userType: "pro", userData: { vipPoints: 0 } });
    await setDoc(doc(db, "kyb/owner"), { kybStatus: "APPROVED", reviewedBy: "admin", reviewedAt: new Date() });
    await setDoc(doc(db, "establishments/est"), { name: "Fiche", ownerUid: "owner", partner: false, createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "events/old"), { establishmentId: "est", title: "Ancien", capacity: 10, free: true, vipCost: 0, registeredCount: 0, createdAt: new Date(), updatedAt: new Date() });
  });
});

after(async () => {
  await env?.cleanup();
});

const ev = (uid, id, claims) => doc(c.fs(uid, claims), "events", id);
const base = () => ({
  establishmentId: "est", establishmentName: "Fiche", city: "Lyon", address: "1 rue X", title: "Dégustation", capacity: 10,
  free: true, vipCost: 0, registeredCount: 0, createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
});
let i = 0;
const create = (extra) => setDoc(ev("owner", `new-${i++}`), { ...base(), ...extra });
const edit = (fields) => updateDoc(ev("owner", "old"), { ...fields, updatedAt: serverTimestamp() });

describe("création par le propriétaire : prix sur place", () => {
  for (const [label, extra] of [
    ["sans paidOnSite (ancienne app)", {}],
    ["paidOnSite false", { paidOnSite: false }],
    ["false + onSitePrice null", { paidOnSite: false, onSitePrice: null }],
    ["true + 15", { paidOnSite: true, onSitePrice: 15 }],
    ["true + 12.5", { paidOnSite: true, onSitePrice: 12.5 }],
  ]) {
    test(label, async () => {
      await assertSucceeds(create(extra));
    });
  }
  for (const [label, extra] of [
    ["onSitePrice 10 sans paidOnSite", { onSitePrice: 10 }],
    ['paidOnSite "oui"', { paidOnSite: "oui" }],
    ["true sans prix", { paidOnSite: true }],
    ...[0, -3, "15"].map((v) => [`true + ${JSON.stringify(v)}`, { paidOnSite: true, onSitePrice: v }]),
    ["false + 10", { paidOnSite: false, onSitePrice: 10 }],
  ]) {
    test(`${label} : refusé`, async () => {
      await assertFails(create(extra));
    });
  }
});

describe("création par le propriétaire : gratuité et compteur", () => {
  test("évènement payant en points : refusé", async () => {
    await assertFails(create({ free: false, vipCost: 30 }));
  });
  test("inscrits non nuls à la création : refusé", async () => {
    await assertFails(create({ registeredCount: 5 }));
  });
  test("champ hors liste : refusé", async () => {
    await assertFails(create({ partnerBadge: true, ownerUid: "owner" }));
  });
  test("évènement pour la fiche d'un autre : refusé", async () => {
    await assertFails(setDoc(ev("autre", "intrus"), base()));
  });
});

describe("modification d'un évènement antérieur", () => {
  test("titre seul", async () => {
    await assertSucceeds(edit({ title: "Nouveau" }));
  });
  test("true + 15, puis false + onSitePrice null", async () => {
    await assertSucceeds(edit({ paidOnSite: true, onSitePrice: 15 }));
    await assertSucceeds(edit({ paidOnSite: false, onSitePrice: null }));
  });
  test("true + 0 : refusé", async () => {
    await assertFails(edit({ paidOnSite: true, onSitePrice: 0 }));
  });
  test('onSitePrice "abc" : refusé', async () => {
    await assertFails(edit({ onSitePrice: "abc" }));
  });
  test("vipCost ou registeredCount par le propriétaire : refusé", async () => {
    await assertFails(edit({ vipCost: 30 }));
    await assertFails(edit({ registeredCount: 3 }));
  });
});

describe("lien d'inscription : absent, null ou https de 500 caractères au plus", () => {
  for (const [label, extra] of [
    ["création sans registrationUrl (ancienne app)", {}],
    ["registrationUrl null", { registrationUrl: null }],
    ["https valide", { registrationUrl: "https://billetterie.example.com/soiree?a=1" }],
    ["https de 500 caractères", { registrationUrl: `https://example.com/${"a".repeat(500 - "https://example.com/".length)}` }],
  ]) {
    test(label, async () => {
      await assertSucceeds(create(extra));
    });
  }
  for (const v of ["http://example.com", "HTTPS://example.com", "Https://example.com", "javascript:alert(1)", "ftp://example.com", "https://", "https://exa mple.com", "pas un lien", "", 42, true, `https://example.com/${"a".repeat(500)}`]) {
    test(`création registrationUrl ${JSON.stringify(v).slice(0, 40)} : refusé`, async () => {
      await assertFails(create({ registrationUrl: v }));
    });
  }
  test("modification : poser un lien", async () => {
    await assertSucceeds(edit({ registrationUrl: "https://example.com/r" }));
  });
  test("modification : lien http ou nombre, refusé", async () => {
    await assertFails(edit({ registrationUrl: "http://example.com/r" }));
    await assertFails(edit({ registrationUrl: 7 }));
  });
  test("modification : effacer le lien (null)", async () => {
    await assertSucceeds(edit({ registrationUrl: null }));
  });
});

describe("administrateur : contrôlé par le seul back-office", () => {
  test("crée un évènement payant sans paidOnSite, puis y écrit un lien", async () => {
    await assertSucceeds(setDoc(ev("admin", "admin-event", { admin: true }), { ...base(), partner: true, free: false, vipCost: 30 }));
    await assertSucceeds(updateDoc(ev("admin", "admin-event", { admin: true }), { registrationUrl: "https://example.com/admin" }));
  });
});
