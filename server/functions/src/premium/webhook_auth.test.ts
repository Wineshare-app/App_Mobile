import { test } from "node:test";
import * as assert from "node:assert/strict";
import { isAuthorized } from "./webhook_auth";

const SECRET = "s3cret-Value_123";

test("en-tête identique au secret : autorisé", () => {
  assert.equal(isAuthorized(SECRET, SECRET), true);
});

test("en-tête différent, de même longueur, plus court ou plus long : refusé", () => {
  assert.equal(isAuthorized("s3cret-Value_124", SECRET), false);
  assert.equal(isAuthorized(SECRET.slice(0, -1), SECRET), false);
  assert.equal(isAuthorized(`${SECRET}x`, SECRET), false);
  assert.equal(isAuthorized(SECRET.toUpperCase(), SECRET), false);
  assert.equal(isAuthorized(`Bearer ${SECRET}`, SECRET), false);
});

test("en-tête absent, vide ou répété (tableau) : refusé", () => {
  assert.equal(isAuthorized(undefined, SECRET), false);
  assert.equal(isAuthorized("", SECRET), false);
  assert.equal(isAuthorized([SECRET], SECRET), false);
  assert.equal(isAuthorized(null, SECRET), false);
});

test("secret non configuré, vide ou blanc : tout est refusé, même un en-tête vide ou égal", () => {
  for (const secret of [undefined, "", "   ", "\n"]) {
    assert.equal(isAuthorized("", secret), false);
    assert.equal(isAuthorized(undefined, secret), false);
    assert.equal(isAuthorized("x", secret), false);
    assert.equal(isAuthorized(secret ?? "", secret), false);
  }
});

test("un saut de ligne laissé au bout du secret (echo | secrets:set) n'empêche pas la comparaison", () => {
  assert.equal(isAuthorized(SECRET, `${SECRET}\n`), true);
  assert.equal(isAuthorized(SECRET, `  ${SECRET} \r\n`), true);
});

test("caractères non ASCII : comparés sur leurs octets", () => {
  assert.equal(isAuthorized("clé-é", "clé-é"), true);
  assert.equal(isAuthorized("clé-e", "clé-é"), false);
});
