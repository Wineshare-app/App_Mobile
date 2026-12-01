import { test } from "node:test";
import * as assert from "node:assert/strict";
import { callableAdapter, sanitizeCallableResult } from "./v2";

test("réponse sans propriété error : rendue telle quelle", () => {
  for (const result of [true, false, null, undefined, 0, "ok", [], { recorded: true }, { declined: false }]) {
    assert.equal(sanitizeCallableResult(result), result);
  }
});

test("{ error } renvoyé par un handler du skeleton : seul le code chaîne de l'erreur sort", () => {
  // Panne réseau de MailerSend (sendResetPassword, sendEmailVerification) : l'erreur porte la clé d'API et le corps de l'e-mail.
  const network = Object.assign(new Error("request to https://api.mailersend.com/v1/email failed"), {
    code: "ECONNREFUSED",
    config: { headers: { Authorization: "Bearer mlsn.cle-secrete" }, data: { html: "lien-de-reinitialisation" } },
  });
  const response = sanitizeCallableResult({ error: network });
  assert.deepEqual(response, { error: { code: "ECONNREFUSED" } });
  assert.ok(!JSON.stringify(response).includes("secrete") && !JSON.stringify(response).includes("lien"));
  // emailIsAlreadyUsed, adresse inconnue : FirebaseAuthError de getUserByEmail.
  const unknownUser = Object.assign(new Error("There is no user record"), { code: "auth/user-not-found", errorInfo: { code: "auth/user-not-found", message: "…" } });
  assert.deepEqual(sanitizeCallableResult({ error: unknownUser }), { error: { code: "auth/user-not-found" } });
});

test("erreur sans code chaîne : « internal », et aucun autre champ de la réponse ne sort", () => {
  // `{ headers, body, statusCode }` : ce que mailer-send-ts lève sur une réponse HTTP d'erreur.
  for (const error of [new Error("boom"), { headers: { "x-request-id": "1" }, body: { message: "x" }, statusCode: 422 }, { code: 500 }, "texte", null, undefined]) {
    assert.deepEqual(sanitizeCallableResult({ error }), { error: { code: "internal" } });
  }
  assert.deepEqual(sanitizeCallableResult({ error: new Error("x"), uid: "a", detail: "y" }), { error: { code: "internal" } });
});

test("la réponse d'erreur reste un objet, ni booléen ni exception : les apps la lisent comme « false »", () => {
  const response = sanitizeCallableResult({ error: new Error("x") });
  assert.equal(typeof response, "object");
  assert.notEqual(response, null);
});

test("adaptateur : le { error } renvoyé par un vrai handler est réduit à son code", async () => {
  // Aucune application Firebase initialisée : `auth()` lève dans le `try` de emailIsAlreadyUsed, qui renvoie `{ error }` — sans réseau.
  const call = callableAdapter("callables/auth/email_is_already_used");
  assert.deepEqual(await call({ data: { email: "a@b.fr" } } as any), { error: { code: "app/no-app" } });
});

test("adaptateur : une HttpsError levée par le handler traverse inchangée", async () => {
  // recordStat lève `invalid-argument` avant tout accès à Firestore.
  const call = callableAdapter("callables/stats/record_stat");
  await assert.rejects(call({ data: { metric: "inconnue" }, auth: undefined } as any), (e: any) => e?.code === "invalid-argument" && /recordStat/.test(e.message));
});
