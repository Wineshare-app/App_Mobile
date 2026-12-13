// Téléchargements des applications : lecture réservée aux administrateurs, aucune écriture client (firestore.rules).
import { after, before, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { doc, getDoc, setDoc } from "firebase/firestore";
import { testEnv } from "./helpers.mjs";

let env;
before(async () => {
  env = await testEnv();
  await env.withSecurityRulesDisabled(async (c) => {
    await setDoc(doc(c.firestore(), "app_stats/downloads"), { android: { total: { client: 1, pro: 0 } } });
  });
});
after(async () => env?.cleanup());

test("un administrateur lit les téléchargements, personne d'autre", async () => {
  await assertSucceeds(getDoc(doc(env.authenticatedContext("root", { admin: true }).firestore(), "app_stats/downloads")));
  await assertFails(getDoc(doc(env.authenticatedContext("anna").firestore(), "app_stats/downloads")));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), "app_stats/downloads")));
});

test("aucune écriture depuis un client, même administrateur", async () => {
  await assertFails(setDoc(doc(env.authenticatedContext("root", { admin: true }).firestore(), "app_stats/downloads"), { android: {} }));
  await assertFails(setDoc(doc(env.authenticatedContext("anna").firestore(), "app_stats/downloads"), { android: {} }));
});
