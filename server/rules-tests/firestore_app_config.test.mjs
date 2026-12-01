// Règles de la collection app_config (firestore.rules) : configuration publique de l'app, lue avant connexion.
// Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { collection, deleteDoc, doc, getDoc, getDocs, setDoc, updateDoc } from "firebase/firestore";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

before(async () => {
  env = await testEnv();
  c = clients(env);
  await seed(env, async (ctx) => {
    await setDoc(doc(ctx.firestore(), "app_config/metadata"), { appName: "WineShare", maintenance: false, cgvu: "<p>CGVU</p>" });
    await setDoc(doc(ctx.firestore(), "app_config/interne"), { valeur: 1 });
  });
});

after(async () => {
  await env?.cleanup();
});

describe("app_config", () => {
  test("metadata : lisible sans connexion", async () => {
    await assertSucceeds(getDoc(doc(c.fs(null), "app_config/metadata")));
  });
  test("metadata : lisible par un compte connecté", async () => {
    await assertSucceeds(getDoc(doc(c.fs("u1"), "app_config/metadata")));
  });
  test("aucun autre document de app_config n'est lisible, et la collection ne se liste pas", async () => {
    await assertFails(getDoc(doc(c.fs(null), "app_config/interne")));
    await assertFails(getDoc(doc(c.fs("u1"), "app_config/interne")));
    await assertFails(getDocs(collection(c.fs("u1"), "app_config")));
  });
  test("aucune écriture sans connexion", async () => {
    await assertFails(updateDoc(doc(c.fs(null), "app_config/metadata"), { maintenance: true }));
    await assertFails(setDoc(doc(c.fs(null), "app_config/autre"), { a: 1 }));
  });
  test("aucune écriture par un compte connecté", async () => {
    await assertFails(updateDoc(doc(c.fs("u1"), "app_config/metadata"), { maintenance: true }));
    await assertFails(setDoc(doc(c.fs("u1"), "app_config/metadata"), { appName: "Autre" }));
    await assertFails(setDoc(doc(c.fs("u1"), "app_config/autre"), { a: 1 }));
    await assertFails(deleteDoc(doc(c.fs("u1"), "app_config/metadata")));
  });
  test("aucune écriture cliente, même par un administrateur", async () => {
    const admin = c.fs("admin", { admin: true });
    await assertFails(updateDoc(doc(admin, "app_config/metadata"), { maintenance: true }));
    await assertFails(setDoc(doc(admin, "app_config/autre"), { a: 1 }));
    await assertFails(deleteDoc(doc(admin, "app_config/metadata")));
  });
});
