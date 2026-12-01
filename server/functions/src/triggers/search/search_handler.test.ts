import { test, mock, afterEach } from "node:test";
import * as assert from "node:assert/strict";
import { type firestore } from "firebase-admin";
import { algoliaWriter, firestoreReader, type DocumentReader, type SearchIndexWriter } from "../../search/store";
import { type SearchRecord } from "../../search/records";
import { searchHandler } from "./search_handler";
import onWriteEstablishmentSearch from "./on_write_establishment_search";
import onWriteWineSearch from "./on_write_wine_search";
import onWriteUserSearch from "./on_write_user_search";

afterEach(() => mock.restoreAll());

const snap = (data?: Record<string, unknown>) => ({ data: () => data }) as unknown as firestore.DocumentSnapshot;
const change = (before?: Record<string, unknown>, after?: Record<string, unknown>) => ({ before: snap(before), after: snap(after) });
const ctx = (id: string) => ({ params: { id } });

function fakeWriter(failWith?: unknown) {
  const calls: string[] = [];
  const writer: SearchIndexWriter = {
    async save(index: string, record: SearchRecord) {
      calls.push(`save ${index} ${record.objectID}`);
      if (failWith !== undefined) throw failWith;
    },
    async remove(index: string, objectID: string) {
      calls.push(`remove ${index} ${objectID}`);
      if (failWith !== undefined) throw failWith;
    },
  };
  return { writer, calls };
}

/** Lecteur factice : l'état COURANT du document, `undefined` s'il n'existe plus. */
const readerOf = (current?: Record<string, unknown>): DocumentReader => ({ read: async () => current });

const est = (extra: Record<string, unknown> = {}) => ({ name: "Le Barav", visible: true, ...extra });
const client = (extra: Record<string, unknown> = {}) => ({ userType: "client", firstname: "Anna", pseudo: "anna", ...extra });

test("déclencheur : création, modification, masquage, suppression", async () => {
  const { writer, calls } = fakeWriter();
  const handler = (current?: Record<string, unknown>) => searchHandler("establishments", "onWriteEstablishmentSearch", writer, readerOf(current));
  await handler(est())(change(undefined, est()), ctx("le-barav"));
  await handler(est({ name: "Le Barav 2" }))(change(est(), est({ name: "Le Barav 2" })), ctx("le-barav"));
  await handler(est({ visible: false }))(change(est(), est({ visible: false })), ctx("le-barav"));
  await handler(undefined)(change(est({ visible: false }), undefined), ctx("le-barav"));
  assert.deepEqual(calls, ["save wineshare_establishments le-barav", "save wineshare_establishments le-barav", "remove wineshare_establishments le-barav"]);
});

test("déclencheur : l'évènement ne fait pas foi, l'état courant du document oui (save périmé après suppression ou masquage = remove)", async () => {
  const { writer, calls } = fakeWriter();
  await searchHandler("users", "onWriteUserSearch", writer, readerOf(undefined))(change(client({ pseudo: "a" }), client({ pseudo: "b" })), ctx("u1"));
  await searchHandler("establishments", "onWriteEstablishmentSearch", writer, readerOf(est({ visible: false })))(change(undefined, est()), ctx("e1"));
  await searchHandler("establishments", "onWriteEstablishmentSearch", writer, readerOf(est({ name: "Plus récent" })))(change(undefined, est()), ctx("e2"));
  assert.deepEqual(calls, ["remove wineshare_users u1", "remove wineshare_establishments e1", "save wineshare_establishments e2"]);
});

test("déclencheur : une écriture sans effet sur l'enregistrement (compteur, présence) n'appelle pas Algolia et ne relit pas Firestore", async () => {
  const { writer, calls } = fakeWriter();
  const reads: string[] = [];
  const run = searchHandler("users", "onWriteUserSearch", writer, { read: async (kind, id) => (reads.push(`${kind}/${id}`), client()) });
  await run(change(client({ userData: { postCount: 1 } }), client({ userData: { postCount: 2 }, isOnline: true })), ctx("u1"));
  assert.deepEqual(calls, []);
  assert.deepEqual(reads, []);
});

test("déclencheur : l'erreur d'Algolia est journalisée puis relancée SANS l'enregistrement, la clé ni la trace de la requête", async () => {
  const apiError = Object.assign(new Error("Invalid Application-ID or API key"), {
    name: "ApiError",
    status: 403,
    stackTrace: [{ request: { data: '{"firstname":"SECRET-PRENOM"}', headers: { "x-algolia-api-key": "SECRET-KEY" } } }],
  });
  const { writer } = fakeWriter(apiError);
  const logged: unknown[][] = [];
  // `logger.error` écrit sur stderr (console d'origine, hors de portée de `mock.method(console, …)`).
  mock.method(process.stderr, "write", (chunk: unknown) => (logged.push([chunk]), true));
  const run = searchHandler("users", "onWriteUserSearch", writer, readerOf(client({ firstname: "SECRET-PRENOM" })));
  const err = await run(change(undefined, client({ firstname: "SECRET-PRENOM" })), ctx("u1")).then(
    () => undefined,
    (e: Error) => e,
  );
  assert.ok(err instanceof Error);
  assert.equal(err.message, "onWriteUserSearch : ApiError 403: Invalid Application-ID or API key");
  assert.equal((err as { cause?: unknown }).cause, undefined);
  assert.ok(JSON.stringify(logged).includes("wineshare_users/u1 : ApiError 403"), "l'échec est journalisé (index, id du document, nom et statut)");
  assert.ok(!JSON.stringify([err.message, err.stack, logged]).includes("SECRET-"), "ni enregistrement, ni clé dans l'erreur ou le journal");
});

test("déclencheur : identifiant du document absent = erreur franche (chemin et déclencheur désaccordés), pas un oubli silencieux", async () => {
  const { writer, calls } = fakeWriter();
  const run = searchHandler("wines", "onWriteWineSearch", writer, readerOf({ name: "Margaux" }));
  await assert.rejects(run(change(undefined, { name: "Margaux" }), { params: {} }), /onWriteWineSearch/);
  assert.deepEqual(calls, []);
});

test("les trois déclencheurs écrivent chacun dans leur index, objectID = id du document (écrivain Algolia remplacé, aucun réseau)", async () => {
  const { writer, calls } = fakeWriter();
  mock.method(algoliaWriter, "save", writer.save);
  mock.method(algoliaWriter, "remove", writer.remove);
  const current: Record<string, Record<string, unknown> | undefined> = { "establishments/e1": est(), "wines/w1": { name: "Margaux" }, "users/u1": client() };
  const reads: string[] = [];
  mock.method(firestoreReader, "read", async (kind: string, id: string) => (reads.push(`${kind}/${id}`), current[`${kind}/${id}`]));
  await onWriteEstablishmentSearch(change(undefined, est()), ctx("e1"));
  await onWriteWineSearch(change(undefined, { name: "Margaux" }), ctx("w1"));
  await onWriteUserSearch(change(undefined, client()), ctx("u1"));
  current["users/u1"] = undefined;
  await onWriteUserSearch(change(client(), undefined), ctx("u1"));
  assert.deepEqual(reads, ["establishments/e1", "wines/w1", "users/u1", "users/u1"]);
  assert.deepEqual(calls, ["save wineshare_establishments e1", "save wineshare_wines w1", "save wineshare_users u1", "remove wineshare_users u1"]);
});
