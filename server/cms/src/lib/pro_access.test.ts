import { test } from "node:test";
import * as assert from "node:assert/strict";
import { isPlausibleEmail, proAccessErrorMessage, proAccessMessage, withoutOwnerUid } from "./pro_access.ts";

test("proAccessErrorMessage : le message du serveur passe pour les motifs connus, sinon un texte neutre", () => {
    for (const code of ["functions/already-exists", "functions/failed-precondition", "functions/not-found", "functions/invalid-argument"]) {
        assert.equal(proAccessErrorMessage({ code, message: "Motif précis." }), "Motif précis.", code);
    }
    assert.equal(proAccessErrorMessage({ code: "functions/internal", message: "Compte créé, mais autre chose." }), "L'opération n'a pas abouti. Réessayez.");
    assert.match(proAccessErrorMessage({ code: "functions/permission-denied", message: "x" }), /administrateur/);
    assert.match(proAccessErrorMessage({ code: "functions/unauthenticated", message: "x" }), /reconnectez-vous/);
    for (const unknown of [null, undefined, new Error("stack secrète"), { code: "functions/unavailable", message: "stack secrète" }]) {
        assert.equal(proAccessErrorMessage(unknown), "L'opération n'a pas abouti. Réessayez.");
    }
});

test("proAccessMessage : e-mail, mot de passe et consigne de connexion", () => {
    const message = proAccessMessage("pro@b.fr", "Ab3_x-9Zq0Lm");
    assert.match(message, /^Votre accès à WineShare Pro/);
    assert.match(message, /E-mail : pro@b\.fr/);
    assert.match(message, /Mot de passe provisoire : Ab3_x-9Zq0Lm/);
    assert.match(message, /« Connexion »/);
    assert.match(message, /numéro de mobile par SMS/);
    assert.match(message, /Paramètres › Sécurité du compte › Mot de passe/);
});

test("isPlausibleEmail : contrôle de saisie avant l'appel (le serveur revalide)", () => {
    assert.equal(isPlausibleEmail(" a@b.fr "), true);
    for (const bad of ["", "a", "a@b", "a b@c.fr"]) assert.equal(isPlausibleEmail(bad), false, bad);
});

test("withoutOwnerUid : le back-office n'écrit jamais ownerUid (un formulaire périmé l'effacerait)", () => {
    assert.deepEqual(withoutOwnerUid({ name: "Bar", ownerUid: null as unknown as string }), { name: "Bar" });
    assert.deepEqual(withoutOwnerUid({ name: "Bar", ownerUid: undefined }), { name: "Bar" });
});
