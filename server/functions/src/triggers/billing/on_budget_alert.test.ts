import { afterEach, beforeEach, test } from "node:test";
import * as assert from "node:assert/strict";
import { onBudgetAlertHandler } from "./on_budget_alert";

/** Évènement Pub/Sub factice : seul `message.json` est lu par le handler. */
const event = (json: unknown) => ({ data: { message: { json } } }) as unknown as Parameters<typeof onBudgetAlertHandler>[0];

const realFetch = globalThis.fetch;
let fetchCalls = 0;

beforeEach(() => {
  fetchCalls = 0;
  globalThis.fetch = (async () => {
    fetchCalls++;
    return new Response("{}", { status: 200 });
  }) as typeof fetch;
});
afterEach(() => {
  globalThis.fetch = realFetch;
});

test("message sans montants : ignoré, la facturation n'est pas touchée", async () => {
  await assert.doesNotReject(onBudgetAlertHandler(event({ budgetDisplayName: "Budget" })));
  assert.equal(fetchCalls, 0);
});

test("montant non numérique : ignoré, la facturation n'est pas touchée", async () => {
  await assert.doesNotReject(onBudgetAlertHandler(event({ costAmount: "120", budgetAmount: 100 })));
  await assert.doesNotReject(onBudgetAlertHandler(event({ costAmount: 120, budgetAmount: null })));
  await assert.doesNotReject(onBudgetAlertHandler(event({ costAmount: Number.NaN, budgetAmount: 100 })));
  assert.equal(fetchCalls, 0);
});

test("message illisible (pas d'objet JSON) : ignoré", async () => {
  await assert.doesNotReject(onBudgetAlertHandler(event(undefined)));
  assert.equal(fetchCalls, 0);
});

test("dépense sous le plafond : aucune action", async () => {
  await assert.doesNotReject(onBudgetAlertHandler(event({ costAmount: 40, budgetAmount: 100 })));
  assert.equal(fetchCalls, 0);
});
