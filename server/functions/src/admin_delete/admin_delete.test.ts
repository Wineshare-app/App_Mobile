import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type AccountDeps, deleteAccountFlow, deleteEstablishmentFlow, type EstablishmentDeps } from "./admin_delete";

const code = (expected: string) => (e: any) => e?.code === expected;

function accountDeps(over: Partial<AccountDeps> = {}, log: string[] = []): AccountDeps {
  const note = (s: string) => async () => void log.push(s);
  return {
    readAuthUser: async () => ({ email: "a@b.fr", isAdmin: false }),
    userDocExists: async () => true,
    recordDeleted: note("trace"),
    deleteAuthUser: note("auth"),
    deleteUserDocs: note("docs"),
    deleteKyb: note("kyb"),
    deleteFiles: async (p) => void log.push(`files:${p}`),
    ownedEstablishments: async () => ["e1", "e2"],
    deleteEstablishment: async (id) => void log.push(`del:${id}`),
    releaseEstablishment: async (id) => void log.push(`release:${id}`),
    freeFounderPlace: note("founder"),
    ...over,
  };
}

test("compte : charge utile invalide, soi-même et administrateur refusés avant toute suppression", async () => {
  const log: string[] = [];
  for (const bad of [null, {}, { uid: "" }, { uid: "a/b" }, { uid: 3 }]) await assert.rejects(deleteAccountFlow(bad, "admin", accountDeps({}, log)), code("invalid-argument"));
  await assert.rejects(deleteAccountFlow({ uid: "admin" }, "admin", accountDeps({}, log)), code("failed-precondition"));
  await assert.rejects(deleteAccountFlow({ uid: "u1" }, "admin", accountDeps({ readAuthUser: async () => ({ email: null, isAdmin: true }) }, log)), code("failed-precondition"));
  assert.deepEqual(log, []);
});

test("compte : introuvable (ni Auth ni fiche) → not-found", async () => {
  await assert.rejects(deleteAccountFlow({ uid: "u1" }, "admin", accountDeps({ readAuthUser: async () => null, userDocExists: async () => false })), code("not-found"));
});

test("compte : par défaut les fiches sont gardées (libérées), le compte Auth part en premier", async () => {
  const log: string[] = [];
  const result = await deleteAccountFlow({ uid: "u1" }, "admin", accountDeps({}, log));
  assert.deepEqual(result, { uid: "u1", authDeleted: true, establishmentsDeleted: 0, establishmentsReleased: 2 });
  assert.deepEqual(log, ["trace", "auth", "release:e1", "release:e2", "docs", "kyb", "founder", "files:users/u1/", "files:kyb/u1/"]);
});

test("compte : deleteEstablishments strictement true supprime les fiches ; « true » en chaîne non", async () => {
  const log: string[] = [];
  const r = await deleteAccountFlow({ uid: "u1", deleteEstablishments: true }, "admin", accountDeps({}, log));
  assert.equal(r.establishmentsDeleted, 2);
  assert.ok(log.includes("del:e1") && !log.some((l) => l.startsWith("release")));
  const kept = await deleteAccountFlow({ uid: "u1", deleteEstablishments: "true" }, "admin", accountDeps());
  assert.equal(kept.establishmentsReleased, 2);
});

test("compte : données orphelines (sans compte Auth) nettoyées sans trace ni suppression Auth", async () => {
  const log: string[] = [];
  const r = await deleteAccountFlow({ uid: "u1" }, "admin", accountDeps({ readAuthUser: async () => null, ownedEstablishments: async () => [] }, log));
  assert.equal(r.authDeleted, false);
  assert.ok(!log.includes("auth") && !log.includes("trace") && log.includes("docs"));
});

test("fiche : id invalide, introuvable ; sinon évènements, fiche et fichiers supprimés", async () => {
  const log: string[] = [];
  const deps: EstablishmentDeps = {
    exists: async (id) => id === "e1",
    deleteDocs: async (id) => void log.push(`docs:${id}`),
    deleteLinked: async () => (log.push("linked"), { events: 2, promotions: 1 }),
    deleteFiles: async (p) => void log.push(p),
  };
  await assert.rejects(deleteEstablishmentFlow({ id: "a/b" }, deps), code("invalid-argument"));
  await assert.rejects(deleteEstablishmentFlow({ id: "zz" }, deps), code("not-found"));
  assert.deepEqual(await deleteEstablishmentFlow({ id: "e1" }, deps), { id: "e1", events: 2, promotions: 1 });
  assert.deepEqual(log, ["linked", "docs:e1", "establishments/e1/", "events/e1/", "promotions/e1/", "wines/e1/"]);
});
