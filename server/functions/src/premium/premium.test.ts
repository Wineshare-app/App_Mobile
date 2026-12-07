import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type Subscription, founderField, inheritedUntil, isStale } from "./premium";

const NOW = 1_700_000_000_000;
const sub: Subscription = { premium: true, premiumUntilMs: NOW + 1000, willRenew: true, store: "STRIPE", environment: "PRODUCTION", lastEventMs: NOW, lastEventId: "evt_1" };

test("founderField : seulement true, jamais false", () => {
  assert.deepEqual(founderField(true), { founder: true });
  for (const v of [false, undefined, null, "true"]) assert.deepEqual(founderField(v), {});
});

test("inheritedUntil : un compte Premium avec une fin future donne sa fin à la fiche", () => {
  assert.equal(inheritedUntil(true, NOW + 1, NOW), NOW + 1);
});

test("inheritedUntil : pas Premium, expiré, sans fin ou fin illisible : rien", () => {
  const cases: [unknown, unknown][] = [[false, NOW + 1], [true, NOW], [true, null], [true, "demain"]];
  for (const [premium, until] of cases) assert.equal(inheritedUntil(premium, until, NOW), null);
});

test("isStale : rejeu ou évènement plus ancien", () => {
  assert.equal(isStale(null, sub), false);
  assert.equal(isStale({ lastEventMs: NOW - 1, lastEventId: "evt_0" }, sub), false);
  assert.equal(isStale({ lastEventMs: NOW - 1, lastEventId: "evt_1" }, sub), true);
  assert.equal(isStale({ lastEventMs: NOW + 1, lastEventId: "evt_2" }, sub), true);
});
