import { test } from "node:test";
import * as assert from "node:assert/strict";
import { fieldForMetric, isValidTargetId, parisDayKey, parisMonthKey } from "./stats_keys";

test("jour Paris en été (UTC+2) : 22:00Z est déjà le lendemain", () => {
  assert.equal(parisDayKey(new Date("2026-09-22T21:59:00Z")), "2026-09-22");
  assert.equal(parisDayKey(new Date("2026-09-22T22:00:00Z")), "2026-09-23");
});

test("jour Paris en hiver (UTC+1) : 23:00Z est déjà le lendemain", () => {
  assert.equal(parisDayKey(new Date("2026-01-15T22:59:59Z")), "2026-01-15");
  assert.equal(parisDayKey(new Date("2026-01-15T23:00:00Z")), "2026-01-16");
});

test("passage d'année à Paris : jour et mois basculent ensemble", () => {
  assert.equal(parisDayKey(new Date("2026-12-31T22:30:00Z")), "2026-12-31");
  assert.equal(parisMonthKey(new Date("2026-12-31T22:30:00Z")), "2026-12");
  assert.equal(parisDayKey(new Date("2026-12-31T23:30:00Z")), "2027-01-01");
  assert.equal(parisMonthKey(new Date("2026-12-31T23:30:00Z")), "2027-01");
});

test("métriques client : seules les 5 attendues, jamais likes/comments ni clés d'Object", () => {
  assert.equal(fieldForMetric("profileView"), "profileViews");
  assert.equal(fieldForMetric("click"), "clicks");
  assert.equal(fieldForMetric("eventView"), "eventViews");
  assert.equal(fieldForMetric("promoView"), "promoViews");
  assert.equal(fieldForMetric("directions"), "directions");
  for (const bad of ["likes", "comments", "reviews", "toString", "__proto__", "", 42, null, undefined]) {
    assert.equal(fieldForMetric(bad), null, String(bad));
  }
});

test("identifiant de cible : non vide, ≤ 128, sans '/'", () => {
  assert.equal(isValidTargetId("le-barav"), true);
  for (const bad of ["", "a/b", "x".repeat(129), 12, null, undefined]) {
    assert.equal(isValidTargetId(bad), false, String(bad));
  }
});
