import { test } from "node:test";
import * as assert from "node:assert/strict";
import { recaptchaGate, verifyRecaptcha, SITEVERIFY_URL, type Verdict } from "./recaptcha";

type Call = { url: string; body: URLSearchParams };

/** `fetch` factice : enregistre les appels et renvoie la réponse fournie (ou lève). */
function fakeFetch(reply: () => Response) {
  const calls: Call[] = [];
  const fn = (async (url: string, init: RequestInit) => {
    calls.push({ url, body: new URLSearchParams(String(init.body)) });
    return reply();
  }) as unknown as typeof fetch;
  return { fn, calls };
}
const json = (body: unknown, status = 200) => () => new Response(JSON.stringify(body), { status });

test("jeton absent ou vide : refusé sans appeler Google", async () => {
  const { fn, calls } = fakeFetch(json({ success: true }));
  for (const token of [undefined, "", "   "]) assert.equal(await verifyRecaptcha(token, "secret", "203.0.113.7", fn), "invalid");
  assert.equal(calls.length, 0);
});

test("envoie le secret, le jeton et l'adresse à l'API siteverify ; jeton validé", async () => {
  const { fn, calls } = fakeFetch(json({ success: true }));
  assert.equal(await verifyRecaptcha("jeton", "le-secret", "203.0.113.7", fn), "valid");
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, SITEVERIFY_URL);
  assert.equal(calls[0].body.get("secret"), "le-secret");
  assert.equal(calls[0].body.get("response"), "jeton");
  assert.equal(calls[0].body.get("remoteip"), "203.0.113.7");
});

test("Google juge le jeton invalide ou expiré : refusé", async () => {
  for (const codes of [["invalid-input-response"], ["timeout-or-duplicate"], []]) {
    assert.equal(await verifyRecaptcha("jeton", "s", "", fakeFetch(json({ success: false, "error-codes": codes })).fn), "invalid", JSON.stringify(codes));
  }
});

test("vérification impossible (réseau, erreur HTTP, réponse illisible, secret refusé par Google) : indisponible, pas un refus", async () => {
  assert.equal(await verifyRecaptcha("jeton", "s", "", fakeFetch(() => { throw new Error("réseau"); }).fn), "unavailable");
  assert.equal(await verifyRecaptcha("jeton", "s", "", fakeFetch(json({ success: true }, 500)).fn), "unavailable");
  assert.equal(await verifyRecaptcha("jeton", "s", "", fakeFetch(() => new Response("pas du json")).fn), "unavailable");
  for (const code of ["invalid-input-secret", "missing-input-secret", "bad-request"]) {
    assert.equal(await verifyRecaptcha("jeton", "s", "", fakeFetch(json({ success: false, "error-codes": [code] })).fn), "unavailable", code);
  }
});

/** Requête et réponse factices pour l'enveloppe ; `seen` recueille le corps reçu par le handler. */
async function gate(body: Record<string, unknown>, verdict: Verdict, secret: () => string = () => "le-secret") {
  const seen: unknown[] = [];
  const res = { code: 0, body: undefined as unknown };
  const response = {
    status(c: number) { res.code = c; return this; },
    send(b: unknown) { res.body = b; return this; },
  };
  const verified: Array<{ token: unknown; ip: string }> = [];
  const verify = async (token: string | undefined, _secret: string, ip: string) => {
    verified.push({ token, ip });
    return verdict;
  };
  const request = { body, get: (h: string) => (h === "x-forwarded-for" ? "203.0.113.7" : undefined), socket: {} };
  await recaptchaGate(secret, verify)(async (r: any) => void seen.push(r.body))(request as any, response as any);
  return { res, seen, verified };
}

test("jeton refusé : 403, le handler n'est pas appelé", async () => {
  const { res, seen, verified } = await gate({ email: "a@b.fr", captcha: "jeton" }, "invalid");
  assert.equal(res.code, 403);
  assert.equal(seen.length, 0);
  assert.deepEqual(verified, [{ token: "jeton", ip: "203.0.113.7" }]);
});

test("jeton accepté : le handler reçoit le corps sans le jeton", async () => {
  const { res, seen } = await gate({ email: "a@b.fr", captcha: "jeton" }, "valid");
  assert.equal(res.code, 0);
  assert.deepEqual(seen, [{ email: "a@b.fr" }]);
});

test("vérification indisponible : le formulaire passe quand même (jamais bloqué par une panne)", async () => {
  const { res, seen } = await gate({ email: "a@b.fr", captcha: "jeton" }, "unavailable");
  assert.equal(res.code, 0);
  assert.deepEqual(seen, [{ email: "a@b.fr" }]);
});

test("secret reCAPTCHA absent : le formulaire passe quand même, sans appeler Google", async () => {
  const { res, seen, verified } = await gate({ email: "a@b.fr", captcha: "jeton" }, "valid", () => {
    throw new Error("Secret RECAPTCHA_SECRET absent");
  });
  assert.equal(res.code, 0);
  assert.deepEqual(seen, [{ email: "a@b.fr" }]);
  assert.equal(verified.length, 0);
});
