import { test } from "node:test";
import * as assert from "node:assert/strict";
import { KYB_STATUSES, kybClaimResultLabel, kybDecision, kybDocuments, kybExtension, kybFileName, kybStatusLabel, REJECTION_REASON_MAX } from "./kyb.ts";

test("kybDecision : accepter pose APPROVED et efface le motif, même si un motif traîne", () => {
    const approved = { error: null, update: { kybStatus: "APPROVED", rejectionReason: null } };
    assert.deepEqual(kybDecision(true), approved);
    assert.deepEqual(kybDecision(true, "ancien motif"), approved);
});

test("kybDecision : refuser exige un motif ; vide, absent ou espaces seuls → erreur et rien à écrire", () => {
    for (const reason of [undefined, null, "", " ", "  \n\t  "]) {
        const result = kybDecision(false, reason);
        assert.match(result.error ?? "", /obligatoire/, JSON.stringify(reason));
        assert.equal(result.update, undefined, JSON.stringify(reason));
    }
});

test("kybDecision : le motif est rogné, et accepté jusqu'à 1000 caractères inclus", () => {
    assert.deepEqual(kybDecision(false, "  Pièce illisible.\n"), { error: null, update: { kybStatus: "REJECTED", rejectionReason: "Pièce illisible." } });
    const exact = "a".repeat(REJECTION_REASON_MAX);
    assert.equal(REJECTION_REASON_MAX, 1000);
    assert.deepEqual(kybDecision(false, exact), { error: null, update: { kybStatus: "REJECTED", rejectionReason: exact } });
    assert.equal(kybDecision(false, ` ${exact} `).error, null, "la limite porte sur le motif rogné");
    const tooLong = kybDecision(false, "a".repeat(REJECTION_REASON_MAX + 1));
    assert.match(tooLong.error ?? "", /1000 caractères \(1001 saisis\)/);
    assert.equal(tooLong.update, undefined);
});

test("kybDocuments : trois pièces dans l'ordre, null quand la pièce manque (licence absente, dossier repris)", () => {
    assert.deepEqual(kybDocuments({ identityDocPath: "kyb/u1/identity", kbisDocPath: "kyb/u1/kbis", license4DocPath: "kyb/u1/license4" }), [
        { key: "identity", label: "Pièce d'identité", path: "kyb/u1/identity" },
        { key: "kbis", label: "Extrait KBIS", path: "kyb/u1/kbis" },
        { key: "license4", label: "Licence IV", path: "kyb/u1/license4" },
    ]);
    assert.deepEqual(kybDocuments({ identityDocPath: "kyb/u1/identity", kbisDocPath: "kyb/u1/kbis", license4DocPath: null }).map((d) => d.path),
        ["kyb/u1/identity", "kyb/u1/kbis", null]);
    assert.deepEqual(kybDocuments({ identityDocPath: "kyb/u1/identity", kbisDocPath: "kyb/u1/kbis" }).map((d) => d.path),
        ["kyb/u1/identity", "kyb/u1/kbis", null], "champ absent");
    for (const migrated of [{ identityDocPath: null, kbisDocPath: null, license4DocPath: null }, {}, null, undefined, { kbisDocPath: "" }, { kbisDocPath: 42 }]) {
        assert.deepEqual(kybDocuments(migrated as never).map((d) => d.path), [null, null, null], JSON.stringify(migrated));
    }
});

test("kybExtension : seuls PDF, JPEG et PNG ont une extension (paramètres et casse ignorés)", () => {
    assert.equal(kybExtension("application/pdf"), ".pdf");
    assert.equal(kybExtension("image/jpeg"), ".jpg");
    assert.equal(kybExtension("image/png"), ".png");
    assert.equal(kybExtension("IMAGE/PNG; charset=binary"), ".png");
    for (const type of ["text/html", "application/octet-stream", "image/gif", "", null, undefined, "constructor", "__proto__"]) {
        assert.equal(kybExtension(type), "", String(type));
    }
});

test("kybFileName : minuscules, sans accents ni caractères spéciaux, extension selon le type", () => {
    assert.equal(kybFileName("Le Barav", "kbis", "application/pdf"), "le-barav-extrait-kbis.pdf");
    assert.equal(kybFileName("Le Barav", "identity", "image/jpeg"), "le-barav-piece-d-identite.jpg");
    assert.equal(kybFileName("Le Barav", "license4", "image/png"), "le-barav-licence-iv.png");
    assert.equal(kybFileName("Château Éclair & Fils (SARL) !", "kbis", "application/pdf"), "chateau-eclair-fils-sarl-extrait-kbis.pdf");
    assert.equal(kybFileName("Œnothèque Müller / Søren", "kbis", "image/png"), "oenotheque-muller-s-ren-extrait-kbis.png");
    assert.equal(kybFileName("  ../../etc/passwd  ", "kbis", "image/png"), "etc-passwd-extrait-kbis.png", "pas de séparateur de chemin");
});

test("kybFileName : type inconnu → sans extension ; raison sociale vide ou illisible → nom de la pièce seul ; raison sociale tronquée", () => {
    assert.equal(kybFileName("Le Barav", "kbis", "application/octet-stream"), "le-barav-extrait-kbis");
    assert.equal(kybFileName("Le Barav", "kbis", undefined), "le-barav-extrait-kbis");
    assert.equal(kybFileName("", "kbis", "application/pdf"), "extrait-kbis.pdf");
    assert.equal(kybFileName(undefined, "identity", "image/jpeg"), "piece-d-identite.jpg");
    assert.equal(kybFileName("!!! ???", "license4", "image/png"), "licence-iv.png");
    const long = kybFileName(`${"a".repeat(59)} bbbbbb`, "kbis", "application/pdf");
    assert.equal(long, `${"a".repeat(59)}-extrait-kbis.pdf`, "60 caractères au plus, sans tiret final");
});

test("kybStatusLabel : libellés français des trois statuts, « Inconnu » sinon", () => {
    assert.deepEqual(KYB_STATUSES.map((s) => kybStatusLabel(s.id)), ["En attente", "Validé", "Refusé"]);
    for (const status of [undefined, null, "", "approved", "OTHER"]) assert.equal(kybStatusLabel(status), "Inconnu", String(status));
});

test("kybClaimResultLabel : le résultat du rattachement, rien tant que le serveur n'a pas écrit", () => {
    assert.match(kybClaimResultLabel("ATTACHED") ?? "", /rattachée au professionnel/);
    assert.match(kybClaimResultLabel("ALREADY_OWNED") ?? "", /un autre compte la gérait déjà/);
    assert.match(kybClaimResultLabel("NOT_FOUND") ?? "", /n'existe plus/);
    for (const unknown of [undefined, null, "", "AUTRE", 42]) assert.equal(kybClaimResultLabel(unknown), null, String(unknown));
});
