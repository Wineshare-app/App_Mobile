import { test } from "node:test";
import * as assert from "node:assert/strict";
import { isAdminClaims } from "./admin";
import { checkArticleBody } from "./article_body";
import { checkEvent, eventFromEstablishment } from "./event_denorm";
import { normalizeName, normalizeTags } from "./normalize";

test("isAdminClaims : seul `admin: true` (booléen) ouvre le back-office", () => {
    assert.equal(isAdminClaims({ admin: true }), true);
    for (const claims of [undefined, null, {}, { admin: false }, { admin: "true" }, { admin: 1 }, { role: "admin" }]) {
        assert.equal(isAdminClaims(claims as never), false, JSON.stringify(claims));
    }
});

test("checkArticleBody : le HTML simple de l'app passe, rien d'autre", () => {
    assert.equal(checkArticleBody("<p>Un <b>millésime</b> et un <strong>domaine</strong>.<br>Suite</p>"), null);
    assert.equal(checkArticleBody("<p>Avec <br/> auto-fermante et <B>majuscules</B></p>"), null);
    assert.equal(checkArticleBody("Texte brut, 5 < 6 et 7 > 3 sans balise"), null);
    assert.match(checkArticleBody("<p>Lien <a href=\"x\">ici</a></p>") ?? "", /<a>/);
    assert.match(checkArticleBody("<script>alert(1)</script>") ?? "", /<script>/);
    assert.match(checkArticleBody("<p onclick=\"x()\">Texte</p>") ?? "", /attribut/);
    assert.match(checkArticleBody("<p>Non fermé") ?? "", /fermée/);
    assert.match(checkArticleBody("<p>Mal <b>imbriqué</p></b>") ?? "", /imbriqu/);
    assert.match(checkArticleBody("") ?? "", /vide/);
    assert.match(checkArticleBody("   ") ?? "", /vide/);
});

test("eventFromEstablishment : nom, ville et adresse recopiés de la fiche ; fiche absente ou illisible → null", () => {
    assert.deepEqual(eventFromEstablishment({ name: "Le Barav", city: "Paris 3e", address: "6 rue Dupuis, Paris 3e", type: "bar" }), {
        establishmentName: "Le Barav", city: "Paris 3e", address: "6 rue Dupuis, Paris 3e",
    });
    assert.deepEqual(eventFromEstablishment({ name: "Sans adresse" }), { establishmentName: "Sans adresse", city: "", address: "" });
    for (const est of [undefined, null, {}, { name: "" }, { name: "  " }, { name: 42 }]) {
        assert.equal(eventFromEstablishment(est as never), null, JSON.stringify(est));
    }
});

test("normalizeName : minuscules et sans accents (comme `nameNormalized` écrit par l'app pro)", () => {
    assert.equal(normalizeName("Le Barav"), "le barav");
    assert.equal(normalizeName("  La Cave d'Or "), "la cave d'or");
    assert.equal(normalizeName("Château Éclair, Œnothèque"), "chateau eclair, œnotheque");
    assert.equal(normalizeName(""), "");
});

test("checkEvent : fin après le début ; gratuit = 0 point ; payant = au moins 1 point", () => {
    const start = new Date("2026-11-20T19:00:00Z"), end = new Date("2026-11-20T22:00:00Z");
    assert.deepEqual(checkEvent({ startAt: start, endAt: end, free: true, vipCost: 50 }), { error: null, free: true, vipCost: 0, paidOnSite: null, onSitePrice: null, registrationUrl: null });
    assert.deepEqual(checkEvent({ startAt: start, endAt: end, free: false, vipCost: 30 }), { error: null, free: false, vipCost: 30, paidOnSite: null, onSitePrice: null, registrationUrl: null });
    assert.deepEqual(checkEvent({ startAt: start, free: true, vipCost: 0 }), { error: null, free: true, vipCost: 0, paidOnSite: null, onSitePrice: null, registrationUrl: null }, "fin facultative");
    assert.match(checkEvent({ startAt: end, endAt: start, free: true, vipCost: 0 }).error ?? "", /après le début/);
    assert.match(checkEvent({ startAt: start, endAt: start, free: true, vipCost: 0 }).error ?? "", /après le début/);
    assert.match(checkEvent({ endAt: end, free: true, vipCost: 0 }).error ?? "", /début/);
    for (const vipCost of [0, -5, undefined, 2.5]) {
        assert.match(checkEvent({ startAt: start, endAt: end, free: false, vipCost }).error ?? "", /point/, String(vipCost));
    }
    const ok = (e: object) => { const { error, paidOnSite, onSitePrice } = checkEvent({ startAt: start, free: true, vipCost: 0, ...e }); return { error, paidOnSite, onSitePrice }; };
    assert.deepEqual(ok({ paidOnSite: true, onSitePrice: 12.5 }), { error: null, paidOnSite: true, onSitePrice: 12.5 });
    assert.deepEqual(ok({ paidOnSite: false, onSitePrice: 20 }), { error: null, paidOnSite: false, onSitePrice: null });
    assert.deepEqual(ok({}), { error: null, paidOnSite: null, onSitePrice: null }, "case jamais touchée");
    assert.deepEqual(ok({ paidOnSite: null, onSitePrice: 5 }), { error: null, paidOnSite: null, onSitePrice: null });
    for (const onSitePrice of [0, -1, undefined]) {
        assert.match(checkEvent({ startAt: start, free: true, vipCost: 0, paidOnSite: true, onSitePrice }).error ?? "", /prix/, String(onSitePrice));
    }
});

test("checkEvent : lien d'inscription facultatif, https seulement, 500 caractères au plus", () => {
    const start = new Date("2026-11-20T19:00:00Z");
    const check = (registrationUrl?: unknown) => checkEvent({ startAt: start, free: true, vipCost: 0, registrationUrl } as never);
    assert.deepEqual([check().error, check().registrationUrl], [null, null]);
    assert.deepEqual([check(null).error, check(null).registrationUrl], [null, null]);
    for (const blank of ["", "   "]) assert.deepEqual([check(blank).error, check(blank).registrationUrl], [null, null], JSON.stringify(blank));
    assert.deepEqual([check(" https://billetterie.example.com/x?a=1 ").error, check(" https://billetterie.example.com/x?a=1 ").registrationUrl], [null, "https://billetterie.example.com/x?a=1"]);
    for (const bad of ["http://example.com", "HTTPS://example.com", "Https://example.com", "javascript:alert(1)", "ftp://example.com", "https://", "https://exa mple.com", "pas un lien", 42, true, `https://example.com/${"a".repeat(500)}`]) {
        assert.match(check(bad).error ?? "", /lien/i, String(bad));
    }
    assert.equal(check(`https://example.com/${"a".repeat(500 - "https://example.com/".length)}`).error, null);
});

test("normalizeTags : espaces, vides, non-chaînes, majuscule initiale, doublons de casse", () => {
    assert.deepEqual(normalizeTags(["  vin   rouge  "]), ["Vin rouge"]);
    assert.deepEqual(normalizeTags(["", "   ", "Bio"]), ["Bio"]);
    assert.deepEqual(normalizeTags([1, null, undefined, {}, ["x"], "Bio"]), ["Bio"]);
    assert.deepEqual(normalizeTags(["bourgogne"]), ["Bourgogne"]);
    assert.deepEqual(normalizeTags(["pinot noir IGP"]), ["Pinot noir IGP"]);
    assert.deepEqual(normalizeTags(["Bourgogne", "bourgogne "]), ["Bourgogne"]);
    assert.deepEqual(normalizeTags(["bio", "Bio"]), ["Bio"]);
    assert.deepEqual(normalizeTags([]), []);
});

test("normalizeTags : une entrée qui n'est pas un tableau donne []", () => {
    for (const input of [undefined, null, "Bio", 3, { 0: "Bio" }]) {
        assert.deepEqual(normalizeTags(input), [], JSON.stringify(input));
    }
});

test("téléchargements : série quotidienne continue avec cumuls, jours manquants à 0", async () => {
    const { buildSeries, periodTotals, lastDays } = await import("./downloads");
    const series = buildSeries({
        ios: { days: { "2026-12-01": { client: 2, pro: 1 }, "2026-12-03": { client: 4, pro: 0 } } },
        android: { days: { "2026-12-02": { client: 1, pro: 0 } } },
    });
    assert.deepEqual(series.map((p) => [p.date, p.ios, p.android, p.cumulative]), [
        ["2026-12-01", 3, 0, 3], ["2026-12-02", 0, 1, 4], ["2026-12-03", 4, 0, 8],
    ]);
    assert.equal(series[2].cumulativeIos, 7);
    assert.deepEqual(buildSeries(null), []);
    assert.deepEqual(buildSeries({ ios: { days: { "2026-12-01": { client: 2, pro: 1 } } } }, "pro").map((p) => p.total), [1]);
    assert.deepEqual(buildSeries({ ios: { days: { "2026-12-01": { client: 2, pro: 1 } } } }, "client").map((p) => p.total), [2]);
    assert.deepEqual(periodTotals(series, 1), { current: 4, previous: 1 });
    assert.equal(lastDays(series, 2).length, 2);
    assert.equal(lastDays(series, 0).length, 3);
});
