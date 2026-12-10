import { test } from "node:test";
import * as assert from "node:assert/strict";
import { format } from "node:util";
import { redact, redactLogArgs } from "./redact";

// Valeurs factices, aux formes réelles : lien d'action Firebase, clé MailerSend (`mlsn.` + 64 hex), jeton de suppression (96 hex), jeton FCM.
const OOB = "AbCdEf123456-xyz_7890ABCDEFGHIJKLMNOPQRSTUVWXYZabcdef";
const LINK = `https://demo-wineshare.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=${OOB}&apiKey=AIzaSyA-fakeFakeFAKE1234567890abcdefghi&lang=fr`;
const MAILER_KEY = `mlsn.${"a1b2c3d4".repeat(8)}`;
const DELETION_TOKEN = "ab12cd34".repeat(12);
const FCM_TOKEN = `dXJ0aW5zdGFsbGF0aW9uSWQ:APA91b${"Hun4MxP5egoKMwt2KZFBaFUH-1RYqx_".repeat(4)}`;
const UID = "Xk3mPq9RtUvW2yZaBcDeFgHiJkL1"; // 28 caractères
const DOC_ID = "AbCdEfGhIjKlMnOpQrSt"; // 20 caractères

/** Erreur relancée par gaxios sur panne réseau : elle porte la configuration de la requête (clé d'API et corps de l'e-mail). */
const networkError = () =>
  Object.assign(new Error("request to https://api.mailersend.com/v1/email failed, reason: connect ECONNREFUSED 127.0.0.1:443"), {
    code: "ECONNREFUSED",
    config: {
      url: "/email",
      baseURL: "https://api.mailersend.com/v1",
      method: "POST",
      headers: { Authorization: `Bearer ${MAILER_KEY}` },
      data: { to: [{ email: "jean.dupont@mail.fr" }], html: `<a href="${LINK}">Réinitialiser</a>` },
    },
  });

const leaks = (value: unknown, ...secrets: string[]) => secrets.filter((secret) => JSON.stringify(value).includes(secret) || format(value).includes(secret));

test("cas réel : le lien de réinitialisation journalisé par sendResetPassword n'est plus utilisable, l'adresse garde sa première lettre et son domaine", () => {
  assert.equal(
    redact(`reset Password link sent to: jean.dupont@mail.fr with link: ${LINK}`),
    "reset Password link sent to: j***@mail.fr with link: https://demo-wineshare.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=[masqué]&apiKey=[masqué]&lang=fr",
  );
});

test("cas réel : l'erreur réseau de MailerSend devient un résumé, sans clé d'API ni corps de l'e-mail", () => {
  const error = networkError();
  const summary = redact(error) as Record<string, unknown>;
  assert.deepEqual(Object.keys(summary), ["name", "message", "code", "stack"]);
  assert.equal(summary.name, "Error");
  assert.equal(summary.message, error.message);
  assert.equal(summary.code, "ECONNREFUSED");
  assert.ok(String(summary.stack).startsWith("Error: request to https://api.mailersend.com/v1/email failed") && String(summary.stack).includes("redact.test"), "la trace d'origine est conservée");
  assert.deepEqual(leaks(summary, MAILER_KEY, "Bearer", "jean.dupont", OOB), []);
  assert.equal(error.config.headers.Authorization, `Bearer ${MAILER_KEY}`, "l'erreur d'origine n'est pas modifiée");
});

test("cas réel : logger.error(\"…\", erreur) garde une instance d'Error (trace et code lisibles), rien d'autre", () => {
  const error = networkError();
  const [prefix, logged] = redactLogArgs(["[Error] sendResetPassword: ", error]);
  assert.equal(prefix, "[Error] sendResetPassword: ");
  assert.ok(logged instanceof Error);
  assert.notEqual(logged, error);
  assert.equal("config" in logged, false);
  const text = format(prefix, logged); // rendu de firebase-functions/logger
  assert.ok(text.includes("connect ECONNREFUSED") && text.includes("code: 'ECONNREFUSED'") && text.includes("redact.test"), text);
  assert.deepEqual(leaks(logged, MAILER_KEY, "Bearer", "jean.dupont", OOB), []);
});

test("cas réel : un objet non-Error porteur de la même configuration perd aussi la clé et le lien", () => {
  const { config } = networkError();
  const copy = redact({ statusCode: 500, config }) as { config: unknown };
  assert.deepEqual(copy, { statusCode: 500, config: { method: "POST", path: "/email" } });
  assert.deepEqual(redact({ headers: config.headers, data: config.data }), {
    headers: { Authorization: "[masqué]" },
    data: { to: [{ email: "j***@mail.fr" }], html: '<a href="https://demo-wineshare.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=[masqué]&apiKey=[masqué]&lang=fr">Réinitialiser</a>' },
  });
});

test("cas réel : le jeton de suppression de compte (96 hexadécimaux) est masqué, seul, dans une phrase, dans une URL ou sous une clé", () => {
  assert.equal(redact(DELETION_TOKEN), "[masqué]");
  assert.equal(redact(`token: ${DELETION_TOKEN}`), "token: [masqué]");
  assert.equal(redact(`https://site.fr/confirm-delete.html?token=${DELETION_TOKEN}&lang=fr`), "https://site.fr/confirm-delete.html?token=[masqué]&lang=fr");
  assert.equal(redact(`/confirm/${DELETION_TOKEN}/done`), "/confirm/[masqué]/done");
  assert.deepEqual(redact({ token: DELETION_TOKEN }), { token: "[masqué]" }); // logger.info("query: ", req.query)
  assert.deepEqual(redactLogArgs(["token: ", DELETION_TOKEN]), ["token: ", "[masqué]"]);
});

test("cas réel : la requête Express entière se réduit à { method, path }", () => {
  const req = {
    method: "POST",
    url: `/?token=${DELETION_TOKEN}`,
    path: "/",
    headers: { authorization: "Bearer abc.def.ghi", cookie: "session=1", "x-forwarded-for": "1.2.3.4" },
    body: { token: DELETION_TOKEN, email: "jean.dupont@mail.fr" },
    query: { token: DELETION_TOKEN },
    rawBody: Buffer.from("secret"),
    socket: { remoteAddress: "1.2.3.4" },
  };
  assert.deepEqual(redact(req), { method: "POST", path: "/" });
  assert.deepEqual(redact({ ...req, path: undefined, url: `/confirm/${DELETION_TOKEN}?token=x` }), { method: "POST", path: "/confirm/[masqué]" });
  assert.deepEqual(redactLogArgs(["url: ", req]), ["url: ", { method: "POST", path: "/" }]);
});

test("cas réel : { uid, code } et les identifiants utiles au débogage sortent inchangés", () => {
  const payload = { uid: UID, code: "auth/email-already-exists" };
  const copy = redact(payload);
  assert.deepEqual(copy, payload);
  assert.notEqual(copy, payload);
  assert.deepEqual(redact({ uid: UID, establishmentId: DOC_ID }), { uid: UID, establishmentId: DOC_ID });
  for (const line of [
    `[Info] onCreateUser : ${UID}`,
    `user ID: ${UID}`,
    `[muxWebhook] video.asset.ready 3f0c8a5e-1b2d-4c6f-9a7b-0d1e2f3a4b5c : post ${DOC_ID} mis à jour`,
    `[Error] muxWebhook evt : asset 01itgOBvgjAbES7Inwvu4kEBtsQ44HFL4AbCdEfGhIjK du post ${DOC_ID} en échec : input`,
    `[quota] posts/${DOC_ID} supprimé : fiche ${DOC_ID} non Premium au-delà de la limite gratuite`,
    "[revenueCatWebhook] refusé : en-tête Authorization incorrect ou secret non configuré",
    "[Error] onWriteUserSearch : wineshare_users/u1 : ApiError 403: Invalid Application-ID or API key",
    "Can't send notification because all user assign don't have a token",
    "    at /workspace/node_modules/@google-cloud/firestore/build/src/reference.js:12:3",
    "    at /workspace/node_modules/.pnpm/firebase-admin@13.7.0/node_modules/firebase-admin/lib/auth.js:1:1",
  ]) {
    assert.equal(redact(line), line);
  }
  for (const value of [0, 42, true, false, null, undefined]) assert.equal(redact(value), value);
});

test("jeton FCM : masqué dans le message de onCreateNotification comme sous une clé", () => {
  assert.equal(redact(`Error while sending notification to token ${FCM_TOKEN}`), "Error while sending notification to token [masqué]");
  assert.deepEqual(redact({ userId: UID, fcmToken: FCM_TOKEN, tokens: [FCM_TOKEN] }), { userId: UID, fcmToken: "[masqué]", tokens: "[masqué]" });
  assert.deepEqual(redact([FCM_TOKEN]), ["[masqué]"]);
});

test("Bearer, clé MailerSend et bloc opaque long : masqués où qu'ils soient", () => {
  assert.equal(redact(`Authorization: Bearer ${MAILER_KEY}`), "Authorization: Bearer [masqué]");
  assert.equal(redact(`clé ${MAILER_KEY} refusée`), "clé mlsn.[masqué] refusée");
  assert.equal(redact(`jeton ${"Zx9-_".repeat(16)} périmé`), "jeton [masqué] périmé"); // 80 caractères sans séparateur
});

test("jeton hexadécimal : masqué à partir de 32 caractères (clé d'API Algolia), lisible en dessous", () => {
  assert.equal(redact("clé 0123456789abcdef0123456789abcdef refusée"), "clé [masqué] refusée");
  assert.equal(redact("clé 0123456789ABCDEF0123456789ABCDEF0 refusée"), "clé [masqué] refusée");
  assert.equal(redact("clé 0123456789abcdef0123456789abcde refusée"), "clé 0123456789abcdef0123456789abcde refusée"); // 31
});

// Erreur réelle d'une requête sans index composite (projet de démonstration) : le bloc décrit l'index, il ne porte aucun secret.
const INDEX_LINK = "https://console.firebase.google.com/v1/r/project/demo-x/firestore/indexes?create_composite=ClBwcm9qZWN0cy9kZW1vLXgvZGF0YWJhc2VzLyhkZWZhdWx0KS9jb2xsZWN0aW9uR3JvdXBzL3Bvc3RzL2luZGV4ZXMvXxABGgwKCGF1dGhvcklkEAEaDQoJY3JlYXRlZEF0EAIaDAoIX19uYW1lX18QAg";

test("lien « créer l'index » d'une erreur Firestore : le bloc de create_composite reste lisible, message et trace compris", () => {
  const message = `9 FAILED_PRECONDITION: The query requires an index. You can create it here: ${INDEX_LINK}`;
  assert.equal(redact(message), message);
  const [, logged] = redactLogArgs(["[Error] onCreatePost : ", Object.assign(new Error(message), { code: 9, details: message })]);
  assert.ok(format(logged).includes(INDEX_LINK));
  // Seul ce paramètre est épargné : le même bloc ailleurs, ou derrière un nom sensible, reste masqué.
  const block = INDEX_LINK.split("=")[1];
  assert.equal(redact(`bloc ${block} inconnu`), "bloc [masqué] inconnu");
  assert.equal(redact(`https://site.fr/?composite=${block}&token=${block}`), "https://site.fr/?composite=[masqué]&token=[masqué]");
  assert.equal(redact(`${INDEX_LINK}&suite=${block}`), `${INDEX_LINK}&suite=[masqué]`);
});

test("chaîne de plus de 10 000 caractères : le début est gardé et masqué, la suite est omise et comptée", () => {
  const exact = "mot ".repeat(2500);
  assert.equal(redact(exact), exact); // 10 000 caractères : entière
  const long = `reset link sent to: jean.dupont@mail.fr with link: ${LINK} ${"mot ".repeat(5000)}`;
  const out = redact(long) as string;
  assert.ok(out.startsWith("reset link sent to: j***@mail.fr with link: https://demo-wineshare.firebaseapp.com/__/auth/action?mode=resetPassword&oobCode=[masqué]&apiKey=[masqué]&lang=fr mot mot "));
  const omitted = Number(/… \[(\d+) caractères omis\]$/.exec(out)?.[1]);
  // Coupée sur le dernier séparateur avant 10 000 : au plus un « mot » (4 caractères) de plus est omis.
  assert.ok(omitted >= long.length - 10_000 && omitted < long.length - 10_000 + 4, String(omitted));
  assert.ok(out.length < 10_100);
});

test("coupure à 10 000 caractères : un secret à cheval dessus est omis en entier, jamais gardé à moitié", () => {
  // Chaque secret commence 10 caractères avant la coupure : son début seul passerait sous le seuil des règles.
  const before = "x ".repeat(4995);
  for (const secret of [DELETION_TOKEN, "jean.dupont@mail.fr", `https://site.fr/?oobCode=${OOB}`]) {
    assert.equal(redact(`${before}${secret} suite`), `${before}… [${secret.length + 6} caractères omis]`, secret);
  }
  assert.equal(redact(`${before}Bearer ${MAILER_KEY} suite`), `${before}Bearer … [${MAILER_KEY.length + 6} caractères omis]`);
  // Aucun séparateur avant la coupure : rien n'est gardé.
  assert.equal(redact("a".repeat(10_001)), "… [10001 caractères omis]");
});

test("jeton de 30 Mo (corps maximal d'une requête) : masqué sans balayer la chaîne", () => {
  const start = Date.now();
  assert.deepEqual(redactLogArgs(["token: ", "a".repeat(30_000_000)]), ["token: ", "… [30000000 caractères omis]"]);
  assert.ok(Date.now() - start < 500, `${Date.now() - start} ms`);
});

test("adresses e-mail : première lettre et domaine conservés", () => {
  assert.equal(redact("Jean jean.dupont+vin@sous.domaine.co.uk Bonjour"), "Jean j***@sous.domaine.co.uk Bonjour");
  assert.equal(redact("a@b.fr, contact@mail.fr."), "a***@b.fr, c***@mail.fr.");
});

test("clés sensibles : valeur remplacée quelle que soit la casse ou la forme du nom ; les autres clés sont conservées", () => {
  assert.deepEqual(
    redact({ Authorization: "x", cookie: "x", "set-cookie": ["x"], password: "x", newPassword: "x", id_token: "x", "x-api-key": "x", apiKey: "x", clientSecret: "x", oobCode: "x", code: "auth/x", statusCode: 202 }),
    { Authorization: "[masqué]", cookie: "[masqué]", "set-cookie": "[masqué]", password: "[masqué]", newPassword: "[masqué]", id_token: "[masqué]", "x-api-key": "[masqué]", apiKey: "[masqué]", clientSecret: "[masqué]", oobCode: "[masqué]", code: "auth/x", statusCode: 202 },
  );
});

test("réponse MailerSend (logger.info(rep)) : reste lisible", () => {
  const rep = { headers: { "content-type": "application/json", "x-message-id": "5e42957d51f1d94a1070a733" }, body: { message: "queued" }, statusCode: 202 };
  assert.deepEqual(redact(rep), rep);
});

test("erreurs : seuls name, message, code, status et stack sortent, y compris imbriquées", () => {
  const apiError = Object.assign(new Error("Invalid key for jean.dupont@mail.fr"), { name: "ApiError", status: 403, stackTrace: [{ request: { headers: { "x-algolia-api-key": "SECRET" } } }] });
  const summary = redact({ cause: apiError }) as { cause: Record<string, unknown> };
  assert.deepEqual(Object.keys(summary.cause), ["name", "message", "status", "stack"]);
  assert.equal(summary.cause.name, "ApiError");
  assert.equal(summary.cause.message, "Invalid key for j***@mail.fr");
  assert.equal(summary.cause.status, 403);
  assert.deepEqual(leaks(summary, "SECRET", "jean.dupont"), []);
});

test("objets et tableaux : profondeur et nombre de clés bornés, cycles coupés, dates et binaire résumés", () => {
  assert.deepEqual(redact({ a: { b: { c: { d: { e: 1 } } } } }), { a: { b: { c: { d: "[profondeur max]" } } } });
  const wide = redact(Array.from({ length: 35 }, (_, i) => i).reduce((all, i) => ({ ...all, [`k${i}`]: i }), {})) as Record<string, unknown>;
  assert.equal(Object.keys(wide).length, 31);
  assert.equal(wide["…"], "5 clés omises");
  const long = redact(Array.from({ length: 35 }, (_, i) => i)) as unknown[];
  assert.equal(long.length, 31);
  assert.equal(long[30], "… 5 de plus");
  const cyclic: Record<string, unknown> = { id: DOC_ID };
  cyclic.self = cyclic;
  cyclic.list = [cyclic];
  assert.deepEqual(redact(cyclic), { id: DOC_ID, self: "[cycle]", list: ["[cycle]"] });
  const shared = { id: DOC_ID };
  assert.deepEqual(redact({ a: shared, b: shared }), { a: shared, b: shared }, "une référence partagée n'est pas un cycle");
  assert.deepEqual(redact({ at: new Date(0), raw: Buffer.from("secret") }), { at: "1970-01-01T00:00:00.000Z", raw: "[binaire 6 octets]" });
});

test("le masquage ne lève jamais : l'objet fautif devient un marqueur, ses voisins sont conservés", () => {
  const hostile = {
    get boom(): string {
      throw new Error("accesseur");
    },
  };
  assert.deepEqual(redact({ uid: UID, hostile }), { uid: UID, hostile: "[masquage impossible]" });
  const proxy = new Proxy({}, {
    ownKeys: () => {
      throw new Error("proxy");
    },
  });
  assert.equal(redact(proxy), "[masquage impossible]");
  assert.deepEqual(redact({ at: new Date(NaN) }), { at: "[masquage impossible]" });
  assert.deepEqual(redactLogArgs([proxy, undefined]), ["[masquage impossible]", undefined]);
});

test("chaînes hostiles à la longueur maximale balayée (10 000 caractères) : aucun motif ne coûte un balayage quadratique", () => {
  const units = ["a", "a.", "a@", "token", "Bearer ", "a:", "0", "a.a@a.", "create_composite", "create_composite="];
  // Le dernier motif est celui qui rend quadratique un lookbehind sur `create_composite=` (830 ms mesurées, contre 70).
  const hostiles = [...units.map((unit) => unit.repeat(9_999 / unit.length)), `create_composite=${"z-".repeat(4_991)}`];
  for (const hostile of hostiles) {
    const start = Date.now();
    // Un séparateur en tête : sans lui la chaîne, d'un seul bloc, serait omise sans être balayée. 30 chaînes par motif.
    redact(Array(30).fill(` ${hostile}`));
    assert.ok(Date.now() - start < 500, `${hostile.slice(0, 24)}… : ${Date.now() - start} ms`);
  }
});
