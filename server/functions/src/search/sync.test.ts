import { test } from "node:test";
import * as assert from "node:assert/strict";
import { describeError, syncSearch } from "./sync";
import { type DocumentReader, type SearchIndexWriter } from "./store";
import { type SearchRecord } from "./records";

/** Écrivain factice : note les appels, n'atteint aucun réseau. */
function fakeWriter(failWith?: unknown) {
  const calls: Array<{ op: "save"; index: string; record: SearchRecord } | { op: "remove"; index: string; objectID: string }> = [];
  const writer: SearchIndexWriter = {
    async save(index, record) {
      calls.push({ op: "save", index, record });
      if (failWith !== undefined) throw failWith;
    },
    async remove(index, objectID) {
      calls.push({ op: "remove", index, objectID });
      if (failWith !== undefined) throw failWith;
    },
  };
  return { writer, calls };
}

const est = (extra: Record<string, unknown> = {}) => ({ name: "Le Barav", visible: true, city: "Paris", ...extra });
const client = (extra: Record<string, unknown> = {}) => ({ userType: "client", firstname: "Anna", lastname: "Clark", pseudo: "anna", ...extra });

/** Lecteur factice : renvoie l'ÉTAT COURANT du document (pas celui de l'évènement) et note chaque lecture. */
function fakeReader(current: unknown, failWith?: unknown) {
  const reads: string[] = [];
  const reader: DocumentReader = {
    async read(kind, id) {
      reads.push(`${kind}/${id}`);
      if (failWith !== undefined) throw failWith;
      return current;
    },
  };
  return { reader, reads };
}

const saved = (calls: ReturnType<typeof fakeWriter>["calls"]) => calls.map((c) => (c.op === "save" ? `save ${c.index} ${c.record.objectID} ${c.record.city ?? ""}`.trim() : `remove ${c.index} ${c.objectID}`));

test("syncSearch : création = save de l'état courant dans le bon index, objectID = id du document", async () => {
  const { writer, calls } = fakeWriter();
  const { reader, reads } = fakeReader(est());
  const action = await syncSearch({ writer, reader }, "establishments", "le-barav", undefined, est());
  assert.equal(action.kind, "save");
  assert.deepEqual(saved(calls), ["save wineshare_establishments le-barav Paris"]);
  assert.deepEqual(reads, ["establishments/le-barav"]);
});

test("syncSearch : modification visible = save ; fiche masquée ou supprimée = remove ; ensuite plus rien", async () => {
  const { writer, calls } = fakeWriter();
  await syncSearch({ writer, reader: fakeReader(est({ city: "Lyon" })).reader }, "establishments", "e1", est(), est({ city: "Lyon" }));
  await syncSearch({ writer, reader: fakeReader(est({ visible: false })).reader }, "establishments", "e1", est(), est({ visible: false }));
  await syncSearch({ writer, reader: fakeReader(undefined).reader }, "establishments", "e1", est(), undefined);
  await syncSearch({ writer, reader: fakeReader(undefined).reader }, "establishments", "e1", est({ visible: false }), undefined);
  assert.deepEqual(saved(calls), ["save wineshare_establishments e1 Lyon", "remove wineshare_establishments e1", "remove wineshare_establishments e1"]);
});

test("évènement en désordre : un save périmé arrivant après la suppression du document = remove (le compte supprimé ne revient pas dans l'index)", async () => {
  const { writer, calls } = fakeWriter();
  const { reader } = fakeReader(undefined); // le document n'existe plus
  const action = await syncSearch({ writer, reader }, "users", "u1", client({ pseudo: "avant" }), client({ pseudo: "apres" }));
  assert.deepEqual(action, { kind: "delete", objectID: "u1" });
  assert.deepEqual(saved(calls), ["remove wineshare_users u1"]);
});

test("évènement en désordre : un save périmé (création ou modification) arrivant après le masquage de la fiche = remove", async () => {
  for (const before of [undefined, est({ city: "Lyon" })]) {
    const { writer, calls } = fakeWriter();
    await syncSearch({ writer, reader: fakeReader(est({ visible: false })).reader }, "establishments", "e1", before, est({ city: "Paris" }));
    assert.deepEqual(saved(calls), ["remove wineshare_establishments e1"]);
  }
});

test("évènement en désordre : état courant plus récent mais indexable = save de l'état COURANT, jamais de la charge de l'évènement", async () => {
  const { writer, calls } = fakeWriter();
  const action = await syncSearch({ writer, reader: fakeReader(est({ city: "Marseille" })).reader }, "establishments", "e1", est({ city: "Paris" }), est({ city: "Lyon" }));
  assert.equal(action.kind, "save");
  assert.deepEqual(saved(calls), ["save wineshare_establishments e1 Marseille"]);
});

test("évènement en désordre : une suppression périmée alors que le document existe de nouveau (ou l'est resté) = save de l'état courant", async () => {
  const { writer, calls } = fakeWriter();
  await syncSearch({ writer, reader: fakeReader(est({ city: "Nice" })).reader }, "establishments", "e1", est(), undefined);
  assert.deepEqual(saved(calls), ["save wineshare_establishments e1 Nice"]);
});

test("évènement en désordre : le compte devenu pro (ou vidé de ses noms) depuis l'évènement n'est pas écrit", async () => {
  for (const current of [client({ userType: "pro" }), client({ firstname: "", lastname: "", pseudo: "" })]) {
    const { writer, calls } = fakeWriter();
    await syncSearch({ writer, reader: fakeReader(current).reader }, "users", "u1", undefined, client());
    assert.deepEqual(saved(calls), ["remove wineshare_users u1"]);
  }
});

test("doublon ou rejeu d'un même évènement : même état final, quel que soit l'ordre (idempotent)", async () => {
  const { writer, calls } = fakeWriter();
  const io = { writer, reader: fakeReader(est({ city: "Lyon" })).reader };
  await syncSearch(io, "establishments", "e1", est(), est({ city: "Lyon" }));
  await syncSearch(io, "establishments", "e1", est(), est({ city: "Lyon" }));
  await syncSearch(io, "establishments", "e1", est({ city: "Paris" }), est({ city: "Marseille" })); // évènement ancien, relu à l'état courant
  assert.deepEqual(new Set(saved(calls)), new Set(["save wineshare_establishments e1 Lyon"]));
});

test("syncSearch : un compteur ou la présence qui change sur users n'appelle ni Algolia ni Firestore", async () => {
  const { writer, calls } = fakeWriter();
  const { reader, reads } = fakeReader(client());
  const action = await syncSearch({ writer, reader }, "users", "u1", client({ userData: { postCount: 1 } }), client({ userData: { postCount: 2 }, isOnline: true, fcmToken: "t" }));
  assert.deepEqual(action, { kind: "skip" });
  assert.equal(calls.length, 0);
  assert.equal(reads.length, 0, "aucune relecture quand l'évènement ne change rien à l'enregistrement");
});

test("syncSearch : aucun enregistrement avant ni après (compte pro, identifiant invalide) = ni lecture ni écriture", async () => {
  const { writer, calls } = fakeWriter();
  const { reader, reads } = fakeReader(client());
  await syncSearch({ writer, reader }, "users", "u2", undefined, client({ userType: "pro" }));
  await syncSearch({ writer, reader }, "users", "a/b", undefined, client());
  assert.equal(calls.length, 0);
  assert.equal(reads.length, 0, "un identifiant invalide n'atteint jamais un chemin Firestore");
});

test("syncSearch : users, vins et index dédiés ; un compte pro ou un vin sans nom n'est jamais écrit", async () => {
  const { writer, calls } = fakeWriter();
  await syncSearch({ writer, reader: fakeReader(client()).reader }, "users", "u1", undefined, client());
  await syncSearch({ writer, reader: fakeReader({ name: "Margaux" }).reader }, "wines", "w1", undefined, { name: "Margaux" });
  await syncSearch({ writer, reader: fakeReader(client({ userType: "pro" })).reader }, "users", "u2", undefined, client({ userType: "pro" }));
  await syncSearch({ writer, reader: fakeReader({ region: "Bordeaux" }).reader }, "wines", "w2", undefined, { region: "Bordeaux" });
  assert.deepEqual(calls.map((c) => (c.op === "save" ? c.index : "")), ["wineshare_users", "wineshare_wines"]);
});

test("syncSearch : l'erreur de l'écrivain ou du lecteur remonte, sans écriture si la lecture échoue", async () => {
  const { writer } = fakeWriter(new Error("boom"));
  await assert.rejects(syncSearch({ writer, reader: fakeReader({ name: "Margaux" }).reader }, "wines", "w1", undefined, { name: "Margaux" }), /boom/);
  const ok = fakeWriter();
  await assert.rejects(syncSearch({ writer: ok.writer, reader: fakeReader(undefined, new Error("lecture")).reader }, "wines", "w1", undefined, { name: "Margaux" }), /lecture/);
  assert.equal(ok.calls.length, 0);
});

test("describeError : nom, statut et message seulement, jamais l'enregistrement ni la trace de la requête", () => {
  const apiError = Object.assign(new Error("Record is too big"), {
    name: "ApiError",
    status: 400,
    stackTrace: [{ request: { data: '{"objectID":"u1","firstname":"SECRET-PRENOM"}', headers: { "x-algolia-api-key": "SECRET-KEY" } } }],
    transporterStackTrace: [{ request: { data: "SECRET-RECORD" } }],
  });
  const out = describeError(apiError);
  assert.equal(out, "ApiError 400: Record is too big");
  for (const secret of ["SECRET-PRENOM", "SECRET-KEY", "SECRET-RECORD"]) assert.ok(!out.includes(secret), secret);
});

test("describeError : valeurs inattendues et message borné", () => {
  assert.equal(describeError(new Error("x")), "Error: x");
  assert.equal(describeError("texte brut"), "Error: ");
  assert.equal(describeError(undefined), "Error: ");
  assert.equal(describeError({ name: "RetryError", message: "m".repeat(1000) }).length, "RetryError: ".length + 300);
});
