import { test } from "node:test";
import * as assert from "node:assert/strict";
import { moderateText, ModerationRequestError } from "./client";

const TOKEN = "ya29.jeton-secret";
const TEXT = "un texte quelconque à modérer";

interface Call {
  url: string;
  init: RequestInit;
}

/** `fetch` factice : enregistre l'appel, répond ce qu'on lui dit (ou échoue). */
function fakeFetch(reply: { status?: number; body?: unknown; throws?: unknown }) {
  const calls: Call[] = [];
  const fetchFn = (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    if (reply.throws !== undefined) throw reply.throws;
    return new Response(typeof reply.body === "string" ? reply.body : JSON.stringify(reply.body ?? {}), { status: reply.status ?? 200 });
  }) as unknown as typeof fetch;
  return { fetchFn, calls };
}

const moderate = (reply: Parameters<typeof fakeFetch>[0], getToken: () => Promise<string> = async () => TOKEN) => {
  const f = fakeFetch(reply);
  return { ...f, result: moderateText({ fetchFn: f.fetchFn, getToken, text: TEXT }) };
};

const rejection = async (promise: Promise<unknown>): Promise<ModerationRequestError> => {
  try {
    await promise;
  } catch (e) {
    assert.ok(e instanceof ModerationRequestError, `erreur inattendue : ${String(e)}`);
    return e;
  }
  throw new assert.AssertionError({ message: "la promesse aurait dû échouer" });
};

test("appel : POST sur documents:moderateText, jeton Bearer, JSON, document PLAIN_TEXT avec le texte ; renvoie les catégories", async () => {
  const { calls, result } = moderate({ body: { moderationCategories: [{ name: "Toxic", confidence: 0.91 }, { name: "Politics", confidence: 0.12 }] } });
  assert.deepEqual(await result, [{ name: "Toxic", confidence: 0.91 }, { name: "Politics", confidence: 0.12 }]);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, "https://language.googleapis.com/v1/documents:moderateText");
  assert.equal(calls[0].init.method, "POST");
  const headers = calls[0].init.headers as Record<string, string>;
  assert.equal(headers.Authorization, `Bearer ${TOKEN}`);
  assert.equal(headers["Content-Type"], "application/json");
  assert.deepEqual(JSON.parse(String(calls[0].init.body)), { document: { type: "PLAIN_TEXT", content: TEXT } });
});

test("réponse sans catégorie ou sans le champ : liste vide", async () => {
  assert.deepEqual(await moderate({ body: { moderationCategories: [] } }).result, []);
  assert.deepEqual(await moderate({ body: {} }).result, []);
});

test("entrées illisibles ignorées : nom ou confiance absents, non numériques ou hors 0-1", async () => {
  const body = { moderationCategories: [{ name: "Insult", confidence: 0.9 }, { confidence: 0.9 }, { name: "Toxic" }, { name: "Toxic", confidence: "0.9" }, { name: "Profanity", confidence: 1.4 }, null, "x"] };
  assert.deepEqual(await moderate({ body }).result, [{ name: "Insult", confidence: 0.9 }]);
});

test("HTTP 403 (API non activée, droit manquant) ou 400 : échec non rejouable, code HTTP dans le message", async () => {
  for (const status of [400, 401, 403]) {
    const e = await rejection(moderate({ status, body: { error: { message: "Cloud Natural Language API has not been used" } } }).result);
    assert.equal(e.retryable, false, String(status));
    assert.match(e.message, new RegExp(`HTTP ${status}`));
  }
});

test("HTTP 429 et 5xx : échec rejouable", async () => {
  for (const status of [429, 500, 503]) assert.equal((await rejection(moderate({ status, body: {} }).result)).retryable, true, String(status));
});

test("réseau ou délai : échec rejouable", async () => {
  const e = await rejection(moderate({ throws: new Error("ECONNRESET") }).result);
  assert.equal(e.retryable, true);
});

test("réponse 200 qui n'est pas du JSON : échec non rejouable", async () => {
  assert.equal((await rejection(moderate({ body: "<html>" }).result)).retryable, false);
});

test("jeton impossible à obtenir : échec rejouable, sans appel réseau", async () => {
  const { calls, result } = moderate({ body: {} }, async () => {
    throw new Error("pas d'identifiants");
  });
  assert.equal((await rejection(result)).retryable, true);
  assert.equal(calls.length, 0);
});

test("aucun message d'erreur ne porte le texte modéré ni le jeton", async () => {
  const bodies = [{ status: 403, body: { error: { message: `refus pour ${TEXT}` } } }, { status: 500, body: {} }, { throws: new Error(`échec sur ${TEXT} avec ${TOKEN}`) }, { body: "<html>" }];
  for (const reply of bodies) {
    const e = await rejection(moderate(reply).result);
    assert.ok(!e.message.includes(TEXT) && !e.message.includes(TOKEN), e.message);
  }
});
