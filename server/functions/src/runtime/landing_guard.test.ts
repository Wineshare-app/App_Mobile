import { test } from "node:test";
import * as assert from "node:assert/strict";
import { contactBody, deletionRequestBody, escapeHtml, landingBase, landingEndpoint, landingGate } from "./landing_guard";
import { generateTemplateLandingPageEmail } from "../template/email_landing_page";
import { generateTemplateAccountDeletionEmail } from "../template/email_delete_account";

const LANDING = "https://wineshare.example";

/** Appelle l'enveloppe avec une requête et une réponse factices ; `seen` recueille le corps reçu par le handler. */
async function call(landingUrl: string, body: unknown, rewrite?: Parameters<ReturnType<typeof landingGate>>[1]) {
  const seen: unknown[] = [];
  const res = { code: 0, body: undefined as unknown };
  const response = {
    status(c: number) { res.code = c; return this; },
    send(b: unknown) { res.body = b; return this; },
  };
  const run = async (request: any) => void seen.push(request.body);
  await landingGate(() => landingUrl)(run, rewrite)({ body } as any, response as any);
  return { res, seen };
}

test("landingBase : fermé si le paramètre est vide ou n'est pas une URL https", () => {
  for (const raw of ["", "   ", "wineshare.example", "http://wineshare.example", "javascript:alert(1)", "//wineshare.example", "https://"]) {
    assert.equal(landingBase(raw), null, JSON.stringify(raw));
  }
});

test("landingBase : origine et chemin, sans barre finale, sans query ni identifiants", () => {
  assert.equal(landingBase("https://wineshare.example"), LANDING);
  assert.equal(landingBase(" https://wineshare.example/ "), LANDING);
  assert.equal(landingBase("https://wineshare.example/landing//"), `${LANDING}/landing`);
  assert.equal(landingBase("https://wineshare.example/fr/?utm=1#haut"), `${LANDING}/fr`);
  assert.equal(landingBase("https://moi:secret@wineshare.example/"), LANDING);
  // Un guillemet ne peut pas sortir de l'attribut href du lien : l'URL est réécrite par l'analyseur.
  assert.ok(!landingBase('https://wineshare.example/a"b')!.includes('"'));
});

test("escapeHtml : les cinq caractères qui ouvrent une balise, une entité ou un attribut", () => {
  assert.equal(escapeHtml(`<script>alert("x")</script> & 'y'`), "&#60;script&#62;alert(&#34;x&#34;)&#60;/script&#62; &#38; &#39;y&#39;");
  assert.equal(escapeHtml("Château d'Yquem, 12 €"), "Château d&#39;Yquem, 12 €");
});

test("contactBody : seuls les quatre champs passent, en chaînes bornées puis échappées", () => {
  const body = contactBody({ name: "Jean <b>", email: "jean@mail.fr", subject: 42, message: "x".repeat(6000), urlPath: "https://pirate.example", extra: { a: 1 } });
  assert.deepEqual(Object.keys(body).sort(), ["email", "message", "name", "subject"]);
  assert.equal(body.name, "Jean &#60;b&#62;");
  assert.equal(body.email, "jean@mail.fr");
  assert.equal(body.subject, "42");
  assert.equal((body.message as string).length, 5000);
  // Borné AVANT l'échappement : une entité n'est jamais coupée en deux.
  assert.equal(contactBody({ name: "<".repeat(500) }).name, "&#60;".repeat(100));
});

test("contactBody : objet, tableau ou champ absent = vide ; adresse absente ou vide = undefined (le handler refuse)", () => {
  // `toString` non appelable : String() lèverait sur cet objet.
  const body = contactBody({ name: { toString: 1 }, subject: ["a", "b"], message: null });
  assert.deepEqual(body, { name: "", email: undefined, subject: "", message: "" });
  assert.equal(contactBody({ email: "" }).email, undefined);
  assert.equal(contactBody({ email: { $ne: "" } }).email, undefined);
});

test("contactBody : rien de ce qu'envoie l'appelant n'ouvre de balise dans l'e-mail", () => {
  const hostile = `"><img src=x onerror=alert(1)><a href='https://pirate.example'>`;
  const body = contactBody({ name: hostile, email: hostile, subject: hostile, message: hostile }) as Record<string, string>;
  const html = generateTemplateLandingPageEmail("WineShare", body.name, body.subject, body.email, body.message);
  assert.ok(!html.includes("<img src=x") && !html.includes("pirate.example'>") && !html.includes(hostile));
});

test("jeton reCAPTCHA du formulaire (`token`) : transmis sous `captcha`, chaîne bornée, sinon absent", () => {
  assert.equal(contactBody({ email: "a@b.fr", token: "jeton" }).captcha, "jeton");
  assert.equal(deletionRequestBody({ email: "a@b.fr", token: "jeton" }, LANDING).captcha, "jeton");
  assert.equal((contactBody({ token: "x".repeat(5000) }).captcha as string).length, 4096);
  for (const token of [undefined, "", 42, { a: 1 }, ["x"]]) {
    assert.ok(!("captcha" in contactBody({ email: "a@b.fr", token })), JSON.stringify(token));
    assert.ok(!("captcha" in deletionRequestBody({ email: "a@b.fr", token }, LANDING)), JSON.stringify(token));
  }
});

test("deletionRequestBody : urlPath est toujours la landing déclarée, jamais celui de l'appelant", () => {
  const body = deletionRequestBody({ email: "jean@mail.fr", urlPath: "https://pirate.example", token: "x" }, LANDING);
  assert.deepEqual(body, { email: "jean@mail.fr", urlPath: LANDING, captcha: "x" });
  const html = generateTemplateAccountDeletionEmail("jean@mail.fr", body.urlPath as string, "jeton", false);
  assert.ok(html.includes(`href="${LANDING}/confirm-delete.html?token=jeton&isDeleted=false"`));
  assert.ok(!html.includes("pirate"));
});

test("deletionRequestBody : l'adresse est une chaîne non vide d'au plus 254 caractères, sinon undefined", () => {
  for (const email of [undefined, null, "", 42, { $ne: "" }, ["a@b.fr"], `${"a".repeat(250)}@b.fr`]) {
    assert.equal(deletionRequestBody({ email }, LANDING).email, undefined, JSON.stringify(email));
  }
});

test("enveloppe : LANDING_URL vide ou invalide = 404 sans appeler le handler", async () => {
  for (const landingUrl of ["", "http://wineshare.example", "n'importe quoi"]) {
    const { res, seen } = await call(landingUrl, { email: "jean@mail.fr" }, contactBody);
    assert.equal(res.code, 404, landingUrl);
    assert.deepEqual(res.body, { error: "not found" });
    assert.equal(seen.length, 0);
  }
});

test("landingEndpoint : process.env.LANDING_URL lue à chaque requête ; absente ou vide = 404", async (t) => {
  const initial = process.env.LANDING_URL;
  t.after(() => (initial === undefined ? delete process.env.LANDING_URL : (process.env.LANDING_URL = initial)));
  const seen: unknown[] = [];
  const endpoint = landingEndpoint(async (request: any) => void seen.push(request.body), deletionRequestBody);
  const codes: number[] = [];
  const response = { status(c: number) { codes.push(c); return this; }, send() { return this; } };
  for (const value of [undefined, "", `${LANDING}/`, undefined]) {
    if (value === undefined) delete process.env.LANDING_URL;
    else process.env.LANDING_URL = value;
    await endpoint({ body: { email: "jean@mail.fr" } } as any, response as any);
  }
  assert.deepEqual(codes, [404, 404, 404]);
  assert.deepEqual(seen, [{ email: "jean@mail.fr", urlPath: LANDING }]);
});

test("enveloppe ouverte : le handler reçoit le corps réécrit, et ne répond pas à sa place", async () => {
  const contact = await call(`${LANDING}/`, { name: "<i>Jean</i>", email: "jean@mail.fr", subject: "Bonjour", message: "Texte" }, contactBody);
  assert.equal(contact.res.code, 0);
  assert.deepEqual(contact.seen, [{ name: "&#60;i&#62;Jean&#60;/i&#62;", email: "jean@mail.fr", subject: "Bonjour", message: "Texte" }]);
  const deletion = await call(`${LANDING}/`, { email: "jean@mail.fr", urlPath: "https://pirate.example" }, deletionRequestBody);
  assert.deepEqual(deletion.seen, [{ email: "jean@mail.fr", urlPath: LANDING }]);
});

test("enveloppe ouverte sans réécriture (deleteAccountByEmail) : corps transmis tel quel", async () => {
  const body = { token: "abc" };
  const { seen } = await call(LANDING, body);
  assert.equal(seen[0], body);
});

test("enveloppe : un corps qui n'est pas un objet est réécrit comme un corps vide", async () => {
  for (const body of [undefined, null, "texte", 12]) {
    const { seen } = await call(LANDING, body, deletionRequestBody);
    assert.deepEqual(seen, [{ email: undefined, urlPath: LANDING }], JSON.stringify(body));
  }
});
