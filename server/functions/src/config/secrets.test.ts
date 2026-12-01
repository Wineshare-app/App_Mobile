import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type SecretParam } from "firebase-functions/params";
import { readSecret } from "./secrets";

/** Secret factice : seuls `name` et `value()` sont lus par `readSecret`. */
const secret = (name: string, value: () => string) => ({ name, value }) as unknown as SecretParam;

test("renvoie la valeur du secret, sans espaces ni saut de ligne autour", () => {
  assert.equal(readSecret(secret("TEST_SECRET", () => "  valeur \n")), "valeur");
});

test("secret vide : erreur qui nomme le secret", () => {
  assert.throws(() => readSecret(secret("TEST_SECRET_VIDE", () => "   ")), /TEST_SECRET_VIDE/);
  assert.throws(() => readSecret(secret("TEST_SECRET_ABSENT", () => "")), /TEST_SECRET_ABSENT/);
});

test("secret illisible (non monté dans la fonction) : erreur qui nomme le secret, sans repli", () => {
  process.env.TEST_SECRET_ILLISIBLE = "valeur-de-repli";
  try {
    assert.throws(
      () =>
        readSecret(
          secret("TEST_SECRET_ILLISIBLE", () => {
            throw new Error("Secret Manager indisponible");
          })
        ),
      /TEST_SECRET_ILLISIBLE/
    );
  } finally {
    delete process.env.TEST_SECRET_ILLISIBLE;
  }
});
