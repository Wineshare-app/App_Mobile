import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type SubscriptionView, FOUNDER_DEADLINE_MS, accessOf, checkoutRefusal, mustMoveToStandard, reserveFounder, trialDaysFor } from "./billing";

const DAY = 86_400_000;
const NOW = Date.parse("2026-12-10T12:00:00Z");
const view = (over: Partial<SubscriptionView> = {}): SubscriptionView => ({
  status: "active", periodStartMs: NOW - DAY, periodEndMs: NOW + 29 * DAY, cancelling: false, founder: false, ...over,
});

test("essai ou abonnement actif : Premium jusqu'à la fin de la période", () => {
  for (const status of ["trialing", "active"]) {
    assert.deepEqual(accessOf([view({ status })], NOW), { premium: true, premiumUntilMs: NOW + 29 * DAY, willRenew: true });
  }
});

test("résiliation demandée : Premium jusqu'à la fin, sans renouvellement", () => {
  assert.equal(accessOf([view({ cancelling: true })], NOW).willRenew, false);
});

test("paiement en échec : 7 jours de délai à compter du début de la période, puis plus rien", () => {
  assert.equal(accessOf([view({ status: "past_due" })], NOW).premiumUntilMs, NOW + 6 * DAY);
  assert.equal(accessOf([view({ status: "past_due", periodStartMs: NOW - 8 * DAY })], NOW).premium, false);
});

test("résilié, impayé, incomplet ou aucun abonnement : pas de Premium", () => {
  for (const status of ["canceled", "unpaid", "incomplete", "incomplete_expired", "paused"]) {
    assert.deepEqual(accessOf([view({ status })], NOW), { premium: false, premiumUntilMs: null, willRenew: false });
  }
  assert.equal(accessOf([], NOW).premium, false);
});

test("un ancien abonnement résilié ne retire pas l'accès donné par un abonnement actif", () => {
  assert.equal(accessOf([view({ status: "canceled" }), view()], NOW).premium, true);
});

test("badge Fondateur : posé par un abonnement Fondateur ouvert seulement", () => {
  assert.equal(accessOf([view({ founder: true, status: "trialing" })], NOW).founder, true);
  assert.equal("founder" in accessOf([view({ founder: true, status: "canceled" })], NOW), false);
});

test("essai : 90 jours Fondateur, 30 jours sinon, aucun après un premier abonnement", () => {
  assert.equal(trialDaysFor("founder", false), 90);
  assert.equal(trialDaysFor("monthly", false), 30);
  assert.equal(trialDaysFor("annual", false), 30);
  assert.equal(trialDaysFor("monthly", true), null);
});

test("refus de paiement : KYB non validé, abonnement en cours, offre Fondateur close", () => {
  const ok = { plan: "founder" as const, kybStatus: "APPROVED", statuses: [] as string[], nowMs: NOW };
  assert.equal(checkoutRefusal(ok), null);
  assert.match(checkoutRefusal({ ...ok, kybStatus: "PENDING" })!, /validé/);
  assert.match(checkoutRefusal({ ...ok, statuses: ["past_due"] })!, /déjà/);
  assert.match(checkoutRefusal({ ...ok, nowMs: FOUNDER_DEADLINE_MS + 1 })!, /terminée/);
  assert.match(checkoutRefusal({ ...ok, statuses: ["canceled"] })!, /nouveaux/);
  assert.equal(checkoutRefusal({ ...ok, plan: "monthly", statuses: ["canceled"] }), null);
});

test("places Fondateur : 50 au plus, les réservations échues se libèrent, les confirmées restent", () => {
  const full: Record<string, number> = {};
  for (let i = 0; i < 50; i++) full[`u${i}`] = 0;
  assert.equal(reserveFounder(full, "new", NOW), null);
  assert.equal(reserveFounder(full, "u1", NOW)!.u1, 0, "une place confirmée ne redevient pas temporaire");
  const next = reserveFounder({ ...full, u0: NOW - 1 }, "new", NOW)!;
  assert.ok(next.new > NOW);
  assert.equal("u0" in next, false);
});

test("passage au tarif Standard après la 12e facture Fondateur payée", () => {
  assert.equal(mustMoveToStandard(true, 11), false);
  assert.equal(mustMoveToStandard(true, 12), true);
  assert.equal(mustMoveToStandard(false, 12), false);
});
