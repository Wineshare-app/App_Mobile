import { test } from "node:test";
import * as assert from "node:assert/strict";
import { establishmentRecord, userRecord, wineRecord, type SearchKind } from "./records";
import { settingsFor, synonymsFor } from "./settings";

const KINDS: SearchKind[] = ["establishments", "wines", "users"];

/** Un enregistrement complet par type : les attributs réglés doivent exister dans ce que les enregistrements portent. */
const sample = {
  establishments: establishmentRecord("e1", { name: "Le Barav", visible: true, location: { lat: 48.8, lng: 2.3 } }),
  wines: wineRecord("w1", { name: "Margaux" }),
  users: userRecord("u1", { userType: "client", firstname: "Anna" }),
};

const attributeOf = (modifier: string): string => modifier.replace(/^(?:filterOnly|searchable|afterDistinct|desc|asc|unordered)\((.+)\)$/, "$1");

test("settingsFor : français puis anglais, pluriels ignorés, mots vides français, tolérance aux fautes, pour les trois index", () => {
  for (const kind of KINDS) {
    const s = settingsFor(kind);
    assert.deepEqual(s.queryLanguages, ["fr", "en"], kind);
    assert.equal(s.ignorePlurals, true, kind);
    assert.deepEqual(s.removeStopWords, ["fr"], kind);
    assert.equal(s.typoTolerance, true, kind);
  }
});

test("settingsFor : le nom d'abord pour les établissements et les vins", () => {
  assert.equal(settingsFor("establishments").searchableAttributes[0], "name");
  assert.equal(settingsFor("wines").searchableAttributes[0], "name");
  assert.deepEqual(settingsFor("users").searchableAttributes, ["firstname", "lastname", "pseudo"]);
});

test("settingsFor : le département et le pays des établissements sont cherchables, derrière le nom, la ville, les tags, la région et le code postal", () => {
  const attrs = settingsFor("establishments").searchableAttributes;
  for (const field of ["department", "country"]) {
    assert.ok(attrs.includes(field), field);
    for (const first of ["name", "city", "tags", "region", "postalCode"]) assert.ok(attrs.indexOf(first) < attrs.indexOf(field), `${first} avant ${field}`);
  }
});

test("settingsFor : établissements, facettes en filterOnly (type, partner, premium) et tri par Premium puis note", () => {
  const s = settingsFor("establishments");
  assert.deepEqual(s.attributesForFaceting, ["filterOnly(type)", "filterOnly(partner)", "filterOnly(premium)"]);
  assert.deepEqual(s.customRanking, ["desc(premium)", "desc(rating)"]);
});

test("settingsFor : ni facette ni tri personnalisé là où l'enregistrement n'a rien à y mettre", () => {
  for (const kind of ["wines", "users"] as const) {
    assert.deepEqual(settingsFor(kind).attributesForFaceting, [], kind);
    assert.deepEqual(settingsFor(kind).customRanking, [], kind);
  }
});

test("settingsFor : chaque attribut réglé est un champ que l'enregistrement porte (rien de privé n'est consultable)", () => {
  for (const kind of KINDS) {
    const record = sample[kind];
    assert.ok(record, kind);
    const s = settingsFor(kind);
    for (const attr of [...s.searchableAttributes, ...s.attributesForFaceting, ...s.customRanking].map(attributeOf)) assert.ok(attr in record, `${kind} : ${attr}`);
  }
});

test("settingsFor : sans doublon dans les attributs consultables, et deux appels ne partagent aucun tableau", () => {
  for (const kind of KINDS) {
    const { searchableAttributes } = settingsFor(kind);
    assert.equal(new Set(searchableAttributes).size, searchableAttributes.length, kind);
  }
  settingsFor("establishments").searchableAttributes.push("email");
  assert.ok(!settingsFor("establishments").searchableAttributes.includes("email"));
});

test("synonymsFor : les synonymes du vin de la spec, au format « regular synonyms » d'Algolia", () => {
  const groups = synonymsFor("establishments").map((s) => s.synonyms);
  assert.deepEqual(groups, [
    ["rouge", "red"],
    ["blanc", "white"],
    ["bulles", "champagne", "crémant", "mousseux", "pétillant"],
    ["cave", "caviste"],
    ["bio", "biologique"],
    ["nature", "naturel"],
    ["bar à vin", "bar a vin"],
  ]);
  for (const s of synonymsFor("establishments")) {
    assert.equal(s.type, "synonym");
    assert.match(s.objectID, /^[a-z0-9-]+$/);
  }
});

test("synonymsFor : identifiants uniques, au moins deux termes non vides par groupe, sans doublon dans un groupe", () => {
  const list = synonymsFor("wines");
  assert.equal(new Set(list.map((s) => s.objectID)).size, list.length);
  for (const { synonyms } of list) {
    assert.ok(synonyms.length >= 2);
    assert.ok(synonyms.every((t) => t.trim() !== "" && t === t.trim()));
    assert.equal(new Set(synonyms).size, synonyms.length);
  }
});

test("synonymsFor : mêmes synonymes pour les fiches et les vins, aucun pour les comptes", () => {
  assert.deepEqual(synonymsFor("wines"), synonymsFor("establishments"));
  assert.deepEqual(synonymsFor("users"), []);
});
