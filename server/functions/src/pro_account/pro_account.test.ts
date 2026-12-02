import { test } from "node:test";
import * as assert from "node:assert/strict";
import { buildProAccountDocs, createProAccountFlow, generatePassword, normalizeEmail, type ProAccountDeps, validateInput } from "./pro_account";

const code = (expected: string) => (e: any) => e?.code === expected;
const NOW = { sentinel: "serverTimestamp" };

test("normalizeEmail : rogné et en minuscules ; invalide → null", () => {
  assert.equal(normalizeEmail("  Jean.Dupont@Mail.FR "), "jean.dupont@mail.fr");
  for (const bad of ["", "   ", "sans-arobase", "a@b", "a b@c.fr", "@mail.fr", "a@@mail.fr", 42, null, undefined, "a@b.fr".padEnd(400, "x")]) {
    assert.equal(normalizeEmail(bad), null, String(bad));
  }
});

test("validateInput : e-mail et identifiant de fiche vérifiés côté serveur", () => {
  assert.deepEqual(validateInput({ email: " A@B.fr ", establishmentId: "fiche1" }), { reset: false, email: "a@b.fr", establishmentId: "fiche1" });
  assert.throws(() => validateInput({ email: "nope", establishmentId: "fiche1" }), code("invalid-argument"));
  for (const id of ["", "a/b", "x".repeat(129), 42, null, undefined]) {
    assert.throws(() => validateInput({ email: "a@b.fr", establishmentId: id }), code("invalid-argument"), String(id));
  }
  assert.deepEqual(validateInput({ reset: true, establishmentId: "fiche1" }), { reset: true, establishmentId: "fiche1" });
  assert.deepEqual(validateInput({ reset: true, email: "nope", establishmentId: "fiche1" }), { reset: true, establishmentId: "fiche1" });
  assert.throws(() => validateInput({ reset: true, establishmentId: "a/b" }), code("invalid-argument"));
  assert.throws(() => validateInput(null), code("invalid-argument"));
  assert.throws(() => validateInput("texte"), code("invalid-argument"));
});

test("buildProAccountDocs : documents exacts, CGU non acceptées, téléphone vide, KYB validé au nom de l'administrateur", () => {
  const d = buildProAccountDocs({ uid: "u1", email: "a@b.fr", establishmentId: "e1", establishmentName: "Cave X", adminUid: "admin1", now: NOW });
  assert.deepEqual(d.user, {
    id: "u1", email: "a@b.fr", phone: null, userType: "pro", cguAccepted: false, cguAcceptedDate: null, profilCompleted: true, createdAt: NOW,
  });
  assert.deepEqual(d.security, { cguAccepted: false, profilCompleted: true, createdAt: NOW });
  assert.deepEqual(d.metadata, { createdAt: NOW, cguAccepted: false });
  assert.deepEqual(d.notifications, {});
  assert.deepEqual(d.kyb, {
    lastName: "", firstName: "", companyName: "Cave X", identityDocPath: null, kbisDocPath: null, license4DocPath: null,
    kybStatus: "APPROVED", rejectionReason: null, submittedAt: null, reviewedAt: NOW, reviewedBy: "admin1", migrated: true,
  });
  assert.deepEqual(d.establishment, { ownerUid: "u1", updatedAt: NOW });
});

test("generatePassword : respecte la politique du projet (minuscule, majuscule, chiffre, caractère spécial), différent à chaque appel", () => {
  // Politique Firebase Auth du projet, appliquée à createUser et updateUser : sans les quatre classes, le compte est refusé.
  for (let i = 0; i < 200; i++) {
    const password = generatePassword();
    assert.ok(password.length >= 12, password);
    for (const required of [/[a-z]/, /[A-Z]/, /[0-9]/, /[!_-]/]) assert.match(password, required);
  }
  assert.notEqual(generatePassword(), generatePassword());
});

type Account = { email: string | null; neverSignedIn: boolean } | null;

function fakeDeps(over: Partial<ProAccountDeps> = {}) {
  const calls: string[] = [];
  const deps: ProAccountDeps = {
    readEstablishment: async () => ({ name: "Cave X", ownerUid: null }),
    createAuthUser: async (email, password) => { calls.push(`create:${email}:${password}`); return "u1"; },
    deleteAuthUser: async (uid) => { calls.push(`delete:${uid}`); },
    attach: async (uid) => { calls.push(`attach:${uid}`); },
    readAccount: async () => ({ email: "pro@b.fr", neverSignedIn: true }),
    sendAccessEmail: async (email, name) => { calls.push(`email:${email}:${name}`); },
    ...over,
  };
  return { deps, calls };
}
const input = { email: "A@b.fr", establishmentId: "e1" };
const resetInput = { reset: true, establishmentId: "e1" };
const owned = async () => ({ name: "Cave X", ownerUid: "owner1" });

test("création nominale : e-mail normalisé, mot de passe interne jamais rendu, e-mail d'accès envoyé après le rattachement", async () => {
  const { deps, calls } = fakeDeps();
  const result = await createProAccountFlow(deps, input, "admin1");
  assert.deepEqual(result, { uid: "u1", email: "a@b.fr", emailSent: true });
  assert.equal("password" in result, false);
  assert.equal(calls.length, 3);
  assert.match(calls[0], /^create:a@b\.fr:.{12,}$/);
  assert.deepEqual(calls.slice(1), ["attach:u1", "email:a@b.fr:Cave X"]);
});

test("création : échec de l'envoi → le compte reste créé, emailSent faux, sans détail de l'erreur", async () => {
  const { deps, calls } = fakeDeps({ sendAccessEmail: async () => { throw new Error("MailerSend secret@x.fr"); } });
  const result = await createProAccountFlow(deps, input, "admin1");
  assert.deepEqual(result, { uid: "u1", email: "a@b.fr", emailSent: false });
  assert.equal(calls.some((c) => c.startsWith("delete:")), false);
});

test("création refusée : aucun e-mail n'est envoyé", async () => {
  const { deps, calls } = fakeDeps({ attach: async () => { throw Object.assign(new Error("x"), { code: "failed-precondition" }); } });
  await assert.rejects(createProAccountFlow(deps, input, "admin1"), code("failed-precondition"));
  assert.equal(calls.some((c) => c.startsWith("email:")), false);
});

test("fiche introuvable ou déjà rattachée : refus avant toute création", async () => {
  for (const [est, expected] of [[null, "not-found"], [{ name: "X", ownerUid: "autre" }, "failed-precondition"]] as const) {
    const { deps, calls } = fakeDeps({ readEstablishment: async () => est });
    await assert.rejects(createProAccountFlow(deps, input, "admin1"), code(expected));
    assert.deepEqual(calls, []);
  }
});

test("e-mail déjà pris par un compte : refus avec le message élargi, rien n'est écrit", async () => {
  const { deps, calls } = fakeDeps({ createAuthUser: async () => { throw Object.assign(new Error("x"), { code: "auth/email-already-exists" }); } });
  await assert.rejects(createProAccountFlow(deps, input, "admin1"), (e: any) =>
    e.code === "already-exists" && e.message === "Cet e-mail est déjà utilisé par un compte (application WineShare ou WineShare Pro) : demandez une autre adresse au professionnel.");
  assert.deepEqual(calls, []);
});

test("rattachement concurrent (fiche prise entre-temps) : compte Auth supprimé, erreur de motif", async () => {
  const { deps, calls } = fakeDeps({ attach: async () => { throw Object.assign(new Error("x"), { code: "failed-precondition" }); } });
  await assert.rejects(createProAccountFlow(deps, input, "admin1"), code("failed-precondition"));
  assert.equal(calls.length, 2);
  assert.match(calls[0], /^create:a@b\.fr:/);
  assert.equal(calls[1], "delete:u1");
});

test("écriture en échec : compensation puis l'erreur remonte, sans détail", async () => {
  const { deps, calls } = fakeDeps({ attach: async () => { throw new Error("boom secret@x.fr"); } });
  await assert.rejects(createProAccountFlow(deps, input, "admin1"), (e: any) => e.code === "internal" && !/secret/.test(e.message));
  assert.equal(calls[1], "delete:u1");
});

test("renvoi nominal : e-mail d'accès envoyé à l'adresse du compte, ni création ni rattachement", async () => {
  const { deps, calls } = fakeDeps({ readEstablishment: owned });
  const result = await createProAccountFlow(deps, resetInput, "admin1");
  assert.deepEqual(result, { uid: "owner1", email: "pro@b.fr", emailSent: true });
  assert.deepEqual(calls, ["email:pro@b.fr:Cave X"]);
});

test("renvoi refusé : fiche introuvable, sans propriétaire, compte disparu, déjà connecté, sans e-mail", async () => {
  const cases: [string, Partial<ProAccountDeps>, string, RegExp][] = [
    ["fiche introuvable", { readEstablishment: async () => null }, "not-found", /Fiche introuvable/],
    ["sans propriétaire", { readEstablishment: async () => ({ name: "X", ownerUid: null }) }, "failed-precondition", /pas encore de compte/],
    ["compte disparu", { readEstablishment: owned, readAccount: async (): Promise<Account> => null }, "not-found", /n'existe plus/],
    ["déjà connecté", { readEstablishment: owned, readAccount: async (): Promise<Account> => ({ email: "pro@b.fr", neverSignedIn: false }) }, "failed-precondition", /Mot de passe oublié/],
    ["sans e-mail", { readEstablishment: owned, readAccount: async (): Promise<Account> => ({ email: null, neverSignedIn: true }) }, "failed-precondition", /pas d'adresse e-mail/],
  ];
  for (const [name, over, expected, text] of cases) {
    const { deps, calls } = fakeDeps(over);
    await assert.rejects(createProAccountFlow(deps, resetInput, "admin1"), (e: any) => e.code === expected && text.test(e.message), name);
    assert.deepEqual(calls, [], name);
  }
});

test("renvoi : échec de l'envoi → internal avec un message neutre", async () => {
  const { deps } = fakeDeps({ readEstablishment: owned, sendAccessEmail: async () => { throw new Error("MailerSend pro@b.fr"); } });
  await assert.rejects(createProAccountFlow(deps, resetInput, "admin1"), (e: any) =>
    e.code === "internal" && e.message === "L'e-mail n'a pas pu être envoyé. Réessayez.");
});

test("reset: \"true\" (chaîne) ou 1 ne prend pas la branche reset : e-mail exigé", async () => {
  for (const reset of ["true", 1]) {
    const { deps, calls } = fakeDeps({ readEstablishment: owned });
    await assert.rejects(createProAccountFlow(deps, { reset, establishmentId: "e1" }, "admin1"), code("invalid-argument"), String(reset));
    assert.deepEqual(calls, []);
  }
});
