import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type Request } from "../runtime/firebase";
import { type Response } from "express";
import { type WebhookDeps, customerIdOf, webhookHandler } from "./webhook";

async function run(over: Partial<WebhookDeps>, method = "POST") {
  const calls: string[] = [];
  const deps: WebhookDeps = {
    verify: () => ({ id: "evt_1", type: "customer.subscription.updated", data: { object: { customer: "cus_1" } } }),
    sync: async (customerId) => { calls.push(`sync ${customerId}`); },
    invoicePaid: async () => { calls.push("invoice"); },
    ...over,
  };
  let status = 0;
  const response = { status(s: number) { status = s; return this; }, set() { return this; }, send() { return this; } };
  const request = { method, get: () => "sig", rawBody: Buffer.from("{}") };
  await webhookHandler(deps)(request as unknown as Request, response as unknown as Response);
  return { status, calls };
}

test("405 hors POST, 400 si la signature est refusée : rien n'est écrit", async () => {
  assert.deepEqual(await run({}, "GET"), { status: 405, calls: [] });
  assert.deepEqual(await run({ verify: () => { throw new Error("signature"); } }), { status: 400, calls: [] });
});

test("évènement d'abonnement : le client Stripe est resynchronisé", async () => {
  assert.deepEqual(await run({}), { status: 200, calls: ["sync cus_1"] });
});

test("évènement non suivi : 200 sans effet", async () => {
  const verify = () => ({ id: "evt_2", type: "charge.succeeded", data: { object: { customer: "cus_1" } } });
  assert.deepEqual(await run({ verify }), { status: 200, calls: [] });
});

test("facture payée : tarif Fondateur vérifié, puis resynchronisation", async () => {
  const verify = () => ({ id: "evt_3", type: "invoice.paid", data: { object: { customer: "cus_1" } } });
  assert.deepEqual(await run({ verify }), { status: 200, calls: ["invoice", "sync cus_1"] });
});

test("écriture en échec : 500, Stripe réessaiera", async () => {
  assert.equal((await run({ sync: async () => { throw new Error("firestore"); } })).status, 500);
});

test("customerIdOf accepte l'identifiant ou l'objet développé", () => {
  assert.equal(customerIdOf({ customer: "cus_1" }), "cus_1");
  assert.equal(customerIdOf({ customer: { id: "cus_2" } }), "cus_2");
  assert.equal(customerIdOf({}), null);
});
