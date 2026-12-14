import { test } from "node:test";
import * as assert from "node:assert/strict";
import { kybJustSubmitted } from "./submission";

test("kybJustSubmitted : première soumission (document créé) et renvoi après refus", () => {
  assert.equal(kybJustSubmitted(undefined, { kybStatus: "PENDING" }), true);
  assert.equal(kybJustSubmitted({ kybStatus: "REJECTED" }, { kybStatus: "PENDING" }), true);
});

test("kybJustSubmitted : rien pour les autres écritures", () => {
  assert.equal(kybJustSubmitted({ kybStatus: "PENDING" }, { kybStatus: "PENDING" }), false, "réécriture sans changement de statut");
  assert.equal(kybJustSubmitted({ kybStatus: "PENDING" }, { kybStatus: "APPROVED" }), false, "validation");
  assert.equal(kybJustSubmitted({ kybStatus: "PENDING" }, { kybStatus: "REJECTED" }), false, "refus");
  assert.equal(kybJustSubmitted({ kybStatus: "APPROVED" }, { kybStatus: "APPROVED", claimResult: "ATTACHED" }), false, "écriture du résultat de claim");
  assert.equal(kybJustSubmitted(undefined, undefined), false);
});
