import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type ClaimDeps, type ClaimResult, claimToProcess, processClaim } from "./claim";

test("claimToProcess : seule la validation d'un dossier portant une demande rattache une fiche", () => {
  const claim = { claimEstablishmentId: "est1" };
  assert.equal(claimToProcess({ kybStatus: "PENDING", ...claim }, { kybStatus: "APPROVED", ...claim }), "est1");
  assert.equal(claimToProcess({ kybStatus: "REJECTED", ...claim }, { kybStatus: "APPROVED", ...claim }), "est1");
  assert.equal(claimToProcess(undefined, { kybStatus: "APPROVED", ...claim }), "est1");
});

test("claimToProcess : rien à faire sans validation, sans demande, ou quand le dossier était déjà validé", () => {
  const claim = { claimEstablishmentId: "est1" };
  assert.equal(claimToProcess({ kybStatus: "APPROVED", ...claim }, { kybStatus: "APPROVED", ...claim, claimResult: "ATTACHED" }), null, "écriture du résultat");
  assert.equal(claimToProcess({ kybStatus: "PENDING", ...claim }, { kybStatus: "REJECTED", ...claim }), null);
  assert.equal(claimToProcess({ kybStatus: "PENDING" }, { kybStatus: "APPROVED" }), null);
  assert.equal(claimToProcess({ kybStatus: "PENDING" }, { kybStatus: "APPROVED", claimEstablishmentId: null }), null);
  assert.equal(claimToProcess({ kybStatus: "PENDING" }, undefined), null);
});

test("claimToProcess : un identifiant de fiche invalide est ignoré", () => {
  for (const id of ["", "a/b", "x".repeat(129), 42, {}, []]) {
    assert.equal(claimToProcess({ kybStatus: "PENDING" }, { kybStatus: "APPROVED", claimEstablishmentId: id }), null, String(id));
  }
});

function fakeDeps(result: ClaimResult) {
  const calls: string[] = [];
  const deps: ClaimDeps = {
    attach: async (uid, est) => { calls.push(`attach:${uid}:${est}`); return result; },
    recordResult: async (uid, r) => { calls.push(`record:${uid}:${r}`); },
  };
  return { deps, calls };
}

test("processClaim : rattache la fiche puis note le résultat sur le dossier", async () => {
  for (const result of ["ATTACHED", "ALREADY_OWNED", "NOT_FOUND"] as const) {
    const { deps, calls } = fakeDeps(result);
    assert.equal(await processClaim(deps, "u1", "est1"), result);
    assert.deepEqual(calls, ["attach:u1:est1", `record:u1:${result}`]);
  }
});

test("processClaim : un échec du rattachement remonte (le déclencheur rejoue) sans rien noter", async () => {
  const calls: string[] = [];
  const deps: ClaimDeps = {
    attach: async () => { throw new Error("transaction"); },
    recordResult: async () => { calls.push("record"); },
  };
  await assert.rejects(processClaim(deps, "u1", "est1"), /transaction/);
  assert.deepEqual(calls, []);
});
