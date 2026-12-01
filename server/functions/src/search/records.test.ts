import { test } from "node:test";
import * as assert from "node:assert/strict";
import { firestore } from "firebase-admin";
import { SEARCH_INDEXES, establishmentRecord, recordOf, searchAction, userRecord, wineRecord } from "./records";

const establishment = (extra: Record<string, unknown> = {}) => ({
  name: "Le Barav", type: "bar", city: "Paris 3e", region: "Île-de-France", department: "Paris", country: "France", postalCode: "75003", address: "6 rue Charles-François Dupuis, Paris 3e",
  tags: ["Tranquille", "Vins nature"], description: "Bar à vin chaleureux.", partner: true, premium: false, rating: 4.2, visible: true,
  location: { lat: 48.8656, lng: 2.3644 },
  // Tout ce qui suit ne doit JAMAIS atteindre l'index.
  ownerUid: "owner-1", contactEmail: "contact@exemple.fr", contactPhone: "+33100000000", openingHours: { mon: { closed: true } },
  images: ["https://picsum.photos/a.jpg"], logoUrl: "https://picsum.photos/logo.jpg", nameNormalized: "le barav", reviewsCount: 86, openUntil: "22h", seed: true,
  ...extra,
});

const user = (extra: Record<string, unknown> = {}) => ({
  id: "u1", firstname: "Anna", lastname: "Clark", pseudo: "anna_clark", userType: "client",
  userProfileImage: { url: "https://cdn.test/full.jpg", compressedUrl: "https://cdn.test/thumb.jpg" },
  // Tout ce qui suit ne doit JAMAIS atteindre l'index.
  email: "anna@example.com", phone: "+33600000000", phoneNumber: "+33600000001", birthdate: "1990-01-01", createdAt: new Date(),
  userData: { city: "Paris", bio: "bio", vipPoints: 10, postCount: 3, friendCount: 2, followerCount: 1 }, fcmToken: "secret-token",
  ...extra,
});

/** Toute valeur de l'enregistrement, aplatie en texte : aucune donnée privée n'y apparaît. */
const flat = (r: unknown) => JSON.stringify(r);

// ───────────────────────── établissements ─────────────────────────

test("establishmentRecord : liste blanche, objectID = id du document, rien de privé", () => {
  assert.deepEqual(establishmentRecord("le-barav", establishment()), {
    objectID: "le-barav", name: "Le Barav", type: "bar", city: "Paris 3e", region: "Île-de-France", department: "Paris", country: "France", postalCode: "75003",
    address: "6 rue Charles-François Dupuis, Paris 3e", tags: [], description: "Bar à vin chaleureux.",
    partner: true, premium: false, rating: 4.2, _geoloc: { lat: 48.8656, lng: 2.3644 },
  });
  const json = flat(establishmentRecord("le-barav", establishment()));
  for (const secret of ["contact@exemple.fr", "+33100000000", "owner-1", "openingHours", "picsum", "nameNormalized", "seed"]) assert.ok(!json.includes(secret), secret);
});

test("establishmentRecord : seule une fiche visible === true est indexée", () => {
  for (const visible of [false, undefined, null, "true", 1, {}]) assert.equal(establishmentRecord("e1", establishment({ visible })), null, String(visible));
});

test("establishmentRecord : un nom absent, vide ou illisible = données illisibles", () => {
  for (const name of [undefined, null, "", "   ", 42, {}, firestore.Timestamp.now()]) assert.equal(establishmentRecord("e1", establishment({ name })), null, String(name));
});

test("establishmentRecord : données qui ne sont pas un objet, ou identifiant invalide", () => {
  for (const data of [undefined, null, "x", 42, true, []]) assert.equal(establishmentRecord("e1", data), null, JSON.stringify(data));
  for (const id of ["", "a/b", "..", "a b", "é", "x".repeat(129), "a\nb", 42, undefined, null]) assert.equal(establishmentRecord(id as string, establishment()), null, String(id));
});

test("establishmentRecord : texte normalisé en chaînes (espaces retirés, non-texte = vide, longueur bornée)", () => {
  const r = establishmentRecord("e1", establishment({ name: "  Le Barav \n", type: 7, city: null, region: undefined, department: 7, country: null, postalCode: { a: 1 }, address: ["x"], description: "d".repeat(5000) }));
  assert.ok(r);
  assert.equal(r.name, "Le Barav");
  for (const k of ["type", "city", "region", "department", "country", "postalCode", "address"]) assert.equal(r[k], "", k);
  assert.equal((r.description as string).length, 1000);
});

test("establishmentRecord : tags = textes non vides, sans doublon, bornés ; autre chose qu'une liste = vide (fiche Premium)", () => {
  assert.deepEqual(establishmentRecord("e1", establishment({ premium: true, tags: [" Terrasse ", "", 3, null, "Terrasse", "Dégustation"] }))?.tags, ["Terrasse", "Dégustation"]);
  assert.equal((establishmentRecord("e1", establishment({ premium: true, tags: Array.from({ length: 500 }, (_, i) => `t${i}`) }))?.tags as string[]).length, 100);
  for (const tags of [undefined, null, "Terrasse", { 0: "x" }, 5]) assert.deepEqual(establishmentRecord("e1", establishment({ premium: true, tags }))?.tags, [], String(tags));
});

test("establishmentRecord : les tags ne sont indexés que pour une fiche Premium (réservés à l'abonnement, invisibles pour les autres)", () => {
  for (const premium of [false, undefined, null, "true", 1]) assert.deepEqual(establishmentRecord("e1", establishment({ premium }))?.tags, [], String(premium));
  assert.deepEqual(establishmentRecord("e1", establishment({ premium: true }))?.tags, ["Tranquille", "Vins nature"]);
});

test("establishmentRecord : partner et premium valent true seulement si le document dit true ; rating = nombre fini, sinon 0", () => {
  const r = establishmentRecord("e1", establishment({ partner: "true", premium: 1, rating: "4.5" }));
  assert.equal(r?.partner, false);
  assert.equal(r?.premium, false);
  assert.equal(r?.rating, 0);
  for (const rating of [NaN, Infinity, -Infinity, null, undefined]) assert.equal(establishmentRecord("e1", establishment({ rating }))?.rating, 0, String(rating));
  assert.equal(establishmentRecord("e1", establishment({ premium: true }))?.premium, true);
});

test("establishmentRecord : _geoloc depuis location{lat,lng}, ou lat/lng à plat (comme EstablishmentModel)", () => {
  assert.deepEqual(establishmentRecord("e1", establishment())?._geoloc, { lat: 48.8656, lng: 2.3644 });
  assert.deepEqual(establishmentRecord("e1", establishment({ location: undefined, lat: 45.76, lng: 4.83 }))?._geoloc, { lat: 45.76, lng: 4.83 });
  assert.deepEqual(establishmentRecord("e1", establishment({ location: { lat: 0, lng: 0 } }))?._geoloc, { lat: 0, lng: 0 });
  assert.deepEqual(establishmentRecord("e1", establishment({ location: { lat: 90, lng: -180 } }))?._geoloc, { lat: 90, lng: -180 });
});

test("establishmentRecord : coordonnées hors bornes, non finies, non numériques ou incomplètes = pas de _geoloc, la fiche reste indexée", () => {
  const bad: unknown[] = [
    { lat: 91, lng: 2 }, { lat: -91, lng: 2 }, { lat: 48, lng: 181 }, { lat: 48, lng: -181 }, { lat: NaN, lng: 2 }, { lat: 48, lng: Infinity },
    { lat: "48.8", lng: "2.3" }, { lat: 48.8 }, { lng: 2.3 }, {}, null, "48.8,2.3", [48.8, 2.3],
    new firestore.GeoPoint(48.8, 2.3), // latitude/longitude et non lat/lng : jamais de GeoPoint dans l'enregistrement
  ];
  for (const location of bad) {
    const r = establishmentRecord("e1", establishment({ location }));
    assert.ok(r, JSON.stringify(location));
    assert.ok(!("_geoloc" in r), JSON.stringify(location));
  }
});

test("establishmentRecord : aucun objet Firestore (Timestamp, GeoPoint, référence) dans l'enregistrement : JSON pur", () => {
  const r = establishmentRecord("e1", establishment({ premium: true, createdAt: firestore.Timestamp.now(), updatedAt: firestore.Timestamp.now(), city: firestore.Timestamp.now(), tags: [firestore.Timestamp.now()] }));
  assert.deepEqual(JSON.parse(JSON.stringify(r)), r);
  assert.equal(r?.city, "");
  assert.deepEqual(r?.tags, []);
});

// ───────────────────────── vins ─────────────────────────

const wine = (extra: Record<string, unknown> = {}) => ({
  name: "Château Margaux 2018", region: "Bordeaux, France", appellation: "Margaux AOC", country: "FR", color: "rouge",
  establishmentIds: ["le-barav", "la-cave-d-or"],
  bottlePrice: 12, glassPrice: null, image: "https://picsum.photos/m.jpg", seed: true,
  ...extra,
});

test("wineRecord : liste blanche, objectID = id du document, prix et image absents", () => {
  assert.deepEqual(wineRecord("chateau-margaux-2018", wine()), {
    objectID: "chateau-margaux-2018", name: "Château Margaux 2018", region: "Bordeaux, France", country: "FR", appellation: "Margaux AOC", color: "rouge",
    establishmentIds: ["le-barav", "la-cave-d-or"],
  });
});

test("wineRecord : un nom absent ou illisible, des données qui n'en sont pas, un identifiant invalide = null", () => {
  for (const name of [undefined, "", "  ", 3, null]) assert.equal(wineRecord("w1", wine({ name })), null, String(name));
  for (const data of [undefined, null, "x", []]) assert.equal(wineRecord("w1", data), null);
  for (const id of ["", "a/b", "x".repeat(129), "é"]) assert.equal(wineRecord(id, wine()), null, id);
});

test("wineRecord : establishmentIds = identifiants valides, sans doublon, bornés ; le reste est écarté", () => {
  assert.deepEqual(wineRecord("w1", wine({ establishmentIds: ["a", "a", "b/c", "", 7, null, "d e", "ok-1"] }))?.establishmentIds, ["a", "ok-1"]);
  assert.equal((wineRecord("w1", wine({ establishmentIds: Array.from({ length: 500 }, (_, i) => `e${i}`) }))?.establishmentIds as string[]).length, 100);
  for (const establishmentIds of [undefined, null, "a", 3]) assert.deepEqual(wineRecord("w1", wine({ establishmentIds }))?.establishmentIds, []);
});

test("wineRecord : texte normalisé, champs absents = chaînes vides", () => {
  const r = wineRecord("w1", { name: " Rully " });
  assert.deepEqual(r, { objectID: "w1", name: "Rully", region: "", country: "", appellation: "", color: "", establishmentIds: [] });
});

// ───────────────────────── utilisateurs ─────────────────────────

test("userRecord : prénom, nom, pseudo et miniature, RIEN d'autre (ni e-mail, ni téléphone, ni compteurs)", () => {
  const r = userRecord("u1", user());
  assert.deepEqual(r, { objectID: "u1", firstname: "Anna", lastname: "Clark", pseudo: "anna_clark", userProfileImage: "https://cdn.test/thumb.jpg" });
  const json = flat(r);
  for (const secret of ["anna@example.com", "+3360000000", "1990", "secret-token", "vipPoints", "bio", "full.jpg", "userData", "createdAt"]) assert.ok(!json.includes(secret), secret);
});

test("userRecord : seuls les comptes userType === \"client\" sont indexés", () => {
  for (const userType of ["pro", "admin", "", undefined, null, "Client", 1]) assert.equal(userRecord("u1", user({ userType })), null, String(userType));
});

test("userRecord : photo = miniature en https seulement ; ni http, ni javascript:, ni data:, ni le plein format", () => {
  const img = (v: unknown) => userRecord("u1", user({ userProfileImage: v }));
  for (const bad of [{ compressedUrl: "http://cdn.test/t.jpg" }, { compressedUrl: "javascript:alert(1)" }, { compressedUrl: "data:image/png;base64,AAAA" }, { compressedUrl: "pas une url" },
    { compressedUrl: "" }, { compressedUrl: 5 }, { url: "https://cdn.test/full.jpg" }, {}, null, undefined, "https://cdn.test/t.jpg", { compressedUrl: `https://cdn.test/${"x".repeat(3000)}` }]) {
    const r = img(bad);
    assert.ok(r, JSON.stringify(bad));
    assert.ok(!("userProfileImage" in r), JSON.stringify(bad));
  }
  assert.equal(img({ compressedUrl: "  https://cdn.test/t.jpg " })?.userProfileImage, "https://cdn.test/t.jpg");
});

test("userRecord : texte normalisé ; un compte sans aucun nom (profil pas encore rempli) n'est pas indexé", () => {
  assert.deepEqual(userRecord("u1", user({ firstname: " Anna ", lastname: null, pseudo: 4, userProfileImage: undefined })), { objectID: "u1", firstname: "Anna", lastname: "", pseudo: "" });
  assert.equal(userRecord("u1", user({ firstname: "", lastname: "  ", pseudo: undefined })), null);
  assert.ok(userRecord("u1", user({ firstname: "", lastname: "", pseudo: "anna_clark" })));
});

test("userRecord : données illisibles ou identifiant invalide = null", () => {
  for (const data of [undefined, null, "x", 42, []]) assert.equal(userRecord("u1", data), null);
  for (const id of ["", "a/b", "x".repeat(129), "é"]) assert.equal(userRecord(id, user()), null, id);
});

// ───────────────────────── décision ─────────────────────────

const rec = (name: string, extra: Record<string, unknown> = {}) => ({ objectID: "e1", name, ...extra });

test("searchAction : création ou changement de l'enregistrement = save", () => {
  assert.deepEqual(searchAction(null, rec("A")), { kind: "save", record: rec("A") });
  assert.deepEqual(searchAction(rec("A"), rec("B")), { kind: "save", record: rec("B") });
  assert.deepEqual(searchAction(rec("A", { tags: ["x"] }), rec("A", { tags: ["x", "y"] })), { kind: "save", record: rec("A", { tags: ["x", "y"] }) });
  assert.deepEqual(searchAction(rec("A", { _geoloc: { lat: 1, lng: 2 } }), rec("A", { _geoloc: { lat: 1, lng: 3 } })).kind, "save");
});

test("searchAction : enregistrement identique (comparaison profonde, ordre des clés indifférent) = skip", () => {
  assert.deepEqual(searchAction(rec("A"), rec("A")), { kind: "skip" });
  assert.deepEqual(searchAction(rec("A", { tags: ["x"], _geoloc: { lat: 1, lng: 2 } }), rec("A", { _geoloc: { lng: 2, lat: 1 }, tags: ["x"] })), { kind: "skip" });
});

test("searchAction : plus d'enregistrement = delete, seulement si l'ancien état en avait un", () => {
  assert.deepEqual(searchAction(rec("A"), null), { kind: "delete", objectID: "e1" });
  assert.deepEqual(searchAction(null, null), { kind: "skip" });
});

test("recordOf / SEARCH_INDEXES : un index et un enregistrement par type", () => {
  assert.deepEqual(SEARCH_INDEXES, { establishments: "wineshare_establishments", wines: "wineshare_wines", users: "wineshare_users" });
  assert.equal(recordOf("establishments", "e1", establishment())?.objectID, "e1");
  assert.equal(recordOf("wines", "w1", wine())?.objectID, "w1");
  assert.equal(recordOf("users", "u1", user())?.objectID, "u1");
  assert.equal(recordOf("users", "u1", undefined), null);
});

test("fiche qui passe visible: false puis supprimée : delete une fois, puis plus rien", () => {
  const before = recordOf("establishments", "e1", establishment());
  const hidden = recordOf("establishments", "e1", establishment({ visible: false }));
  assert.deepEqual(searchAction(before, hidden), { kind: "delete", objectID: "e1" });
  assert.deepEqual(searchAction(hidden, recordOf("establishments", "e1", undefined)), { kind: "skip" });
});

test("compte : un compteur, la présence ou un jeton qui change = skip (écritures très fréquentes sur users)", () => {
  const a = recordOf("users", "u1", user());
  const counters = recordOf("users", "u1", user({ userData: { postCount: 4, friendCount: 3, vipPoints: 20 } }));
  const presence = recordOf("users", "u1", user({ isOnline: true, lastSeen: new Date(), fcmToken: "autre" }));
  assert.deepEqual(searchAction(a, counters), { kind: "skip" });
  assert.deepEqual(searchAction(a, presence), { kind: "skip" });
  assert.equal(searchAction(a, recordOf("users", "u1", user({ pseudo: "anna2" }))).kind, "save");
  assert.equal(searchAction(a, recordOf("users", "u1", user({ userType: "pro" }))).kind, "delete");
});

test("compte supprimé ou jamais indexable : delete / skip", () => {
  const a = recordOf("users", "u1", user());
  assert.deepEqual(searchAction(a, recordOf("users", "u1", undefined)), { kind: "delete", objectID: "u1" });
  assert.deepEqual(searchAction(recordOf("users", "u2", user({ userType: "pro" })), recordOf("users", "u2", undefined)), { kind: "skip" });
});

test("document du seed : indexé comme les autres (les données de démo doivent être cherchables)", () => {
  assert.ok(establishmentRecord("le-barav", establishment({ seed: true })));
  assert.ok(wineRecord("w1", wine({ seed: true })));
  assert.ok(userRecord("seed-anna", user({ seed: true })));
});
