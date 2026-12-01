import { test } from "node:test";
import * as assert from "node:assert/strict";
import { denyAll, isAdminCaller, ownerCallableAdapter, ownsEmail, ownsUid } from "./owner_guard";

const auth = (uid: string) => ({ uid, token: {} }) as any;
const code = (expected: string) => (e: any) => e?.code === expected;
// Annuaire factice : jean@mail.fr appartient au compte « jean ».
const uidOf = async (email: string) => (email.toLowerCase() === "jean@mail.fr" ? "jean" : undefined);

test("ownsUid : seul le titulaire du jeton passe", () => {
  assert.equal(ownsUid({ uid: "a" }, auth("a")), true);
  assert.equal(ownsUid({ uid: "b" }, auth("a")), false);
  assert.equal(ownsUid({}, auth("a")), false);
  assert.equal(ownsUid(null, auth("a")), false);
  assert.equal(ownsUid({ uid: 42 }, auth("42")), false);
});

test("ownsEmail : le compte qui porte l'adresse est celui du jeton, résolu par uid (le claim e-mail du jeton peut être périmé)", async () => {
  const owns = ownsEmail(uidOf);
  assert.equal(await owns({ email: "Jean@Mail.fr" }, auth("jean")), true);
  assert.equal(await owns({ email: "jean@mail.fr" }, auth("pirate")), false); // adresse d'un autre
  assert.equal(await owns({ email: "inconnu@mail.fr" }, auth("jean")), false); // adresse sans compte
  assert.equal(await owns({}, auth("jean")), false);
  assert.equal(await owns(null, auth("jean")), false);
  assert.equal(await owns({ email: 42 }, auth("jean")), false);
});

test("adaptateur : refus avant tout chargement du handler", async () => {
  const call = ownerCallableAdapter("callables/auth/delete_account", ownsUid);
  await assert.rejects(call({ data: { uid: "a" }, auth: undefined } as any), code("unauthenticated"));
  await assert.rejects(call({ data: { uid: "victime" }, auth: auth("pirate") } as any), code("permission-denied"));
  await assert.rejects(call({ data: undefined, auth: auth("pirate") } as any), code("permission-denied"));
});

test("adaptateur : chaque refus est journalisé avec le module et l'uid de l'appelant, jamais la charge utile", async (t) => {
  const written: string[] = [];
  // Les avertissements partent sur stderr (console d'origine, comme dans search_handler.test.ts).
  t.mock.method(process.stderr, "write", (chunk: unknown) => (written.push(String(chunk)), true));
  const call = ownerCallableAdapter("callables/auth/delete_account", ownsUid);
  await assert.rejects(call({ data: { uid: "victime" }, auth: undefined } as any), code("unauthenticated"));
  await assert.rejects(call({ data: { uid: "victime" }, auth: auth("pirate") } as any), code("permission-denied"));
  t.mock.restoreAll();
  const entries = written.filter((line) => line.includes("[garde]")).map((line) => JSON.parse(line));
  assert.deepEqual(entries, [
    { severity: "WARNING", message: "[garde] callables/auth/delete_account refusé : appelant non connecté" },
    { uid: "pirate", severity: "WARNING", message: "[garde] callables/auth/delete_account refusé : droit insuffisant" },
  ]);
  assert.ok(!written.join("").includes("victime"));
});

test("adaptateur : un garde asynchrone refuse aussi", async () => {
  const call = ownerCallableAdapter("callables/auth/change_email", ownsEmail(uidOf));
  await assert.rejects(call({ data: { email: "jean@mail.fr", newEmail: "x@y.fr" }, auth: auth("pirate") } as any), code("permission-denied"));
});

test("addNotification fermé à tous : refusé avec ou sans jeton, même au nom de l'appelant, avant tout chargement du handler", async () => {
  const call = ownerCallableAdapter("callables/notifications/add_notification", denyAll);
  await assert.rejects(call({ data: { senderId: "a", addNotifTo: ["b"] }, auth: undefined } as any), code("unauthenticated"));
  await assert.rejects(call({ data: { senderId: "a", addNotifTo: ["b"] }, auth: auth("a") } as any), code("permission-denied"));
  await assert.rejects(call({ data: undefined, auth: auth("a") } as any), code("permission-denied"));
});

test("isAdminCaller : seul le booléen true du claim admin passe (une chaîne « true » est refusée)", () => {
  const withToken = (token: any) => ({ uid: "a", token }) as any;
  assert.equal(isAdminCaller(null, withToken({ admin: true })), true);
  for (const token of [{}, { admin: "true" }, { admin: 1 }, { admin: false }, { admin: null }, undefined]) {
    assert.equal(isAdminCaller(null, withToken(token)), false, JSON.stringify(token));
  }
});

test("adaptateur administrateur : sans connexion ou sans claim admin, refus avant le handler, avec le message dédié", async () => {
  const call = ownerCallableAdapter("callables/admin/create_pro_account", isAdminCaller, "Action réservée aux administrateurs.");
  await assert.rejects(call({ data: {}, auth: undefined } as any), code("unauthenticated"));
  await assert.rejects(call({ data: {}, auth: { uid: "a", token: { admin: "true" } } } as any), (e: any) => e.code === "permission-denied" && /administrateurs/.test(e.message));
});
