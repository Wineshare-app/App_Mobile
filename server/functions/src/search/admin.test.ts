import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type AdminClient, applySettings, replaceIndex } from "./admin";
import { settingsFor, synonymsFor } from "./settings";

/** Client factice : note les appels (nom, arguments), n'atteint aucun réseau. */
function fakeClient() {
  const calls: Array<{ method: string; args: any }> = [];
  const record = (method: string, result: unknown = {}) => async (args: unknown) => {
    calls.push({ method, args });
    return result;
  };
  const client = {
    setSettings: record("setSettings", { taskID: 11 }),
    saveSynonyms: record("saveSynonyms", { taskID: 12 }),
    replaceAllObjects: record("replaceAllObjects"),
    waitForTask: record("waitForTask"),
  } as unknown as AdminClient;
  return { client, calls };
}

test("applySettings : réglages puis synonymes en remplacement complet (idempotent), sur le bon index, et attend leur fin", async () => {
  const { client, calls } = fakeClient();
  await applySettings(client, "establishments");
  assert.deepEqual(calls.map((c) => c.method), ["setSettings", "saveSynonyms", "waitForTask", "waitForTask"]);
  assert.deepEqual(calls[0].args, { indexName: "wineshare_establishments", indexSettings: settingsFor("establishments") });
  assert.deepEqual(calls[1].args, { indexName: "wineshare_establishments", synonymHit: synonymsFor("establishments"), replaceExistingSynonyms: true });
  assert.deepEqual(calls[2].args, { indexName: "wineshare_establishments", taskID: 11 });
  assert.deepEqual(calls[3].args, { indexName: "wineshare_establishments", taskID: 12 });
});

test("applySettings : les comptes n'ont aucun synonyme, la liste vide remplace quand même l'existante", async () => {
  const { client, calls } = fakeClient();
  await applySettings(client, "users");
  assert.deepEqual(calls[1].args, { indexName: "wineshare_users", synonymHit: [], replaceExistingSynonyms: true });
});

test("replaceIndex : remplace tout l'index par les enregistrements (lots de 1000 par la bibliothèque)", async () => {
  const { client, calls } = fakeClient();
  const records = [{ objectID: "w1", name: "A" }, { objectID: "w2", name: "B" }];
  assert.equal(await replaceIndex(client, "wines", records), 2);
  assert.deepEqual(calls, [{ method: "replaceAllObjects", args: { indexName: "wineshare_wines", objects: records, batchSize: 1000 } }]);
});

test("replaceIndex : aucun enregistrement = index laissé intact (un Firestore vide ou mal pointé ne vide pas l'index)", async () => {
  const { client, calls } = fakeClient();
  assert.equal(await replaceIndex(client, "users", []), 0);
  assert.equal(calls.length, 0);
});
