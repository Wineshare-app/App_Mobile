import { test } from "node:test";
import * as assert from "node:assert/strict";
import { copyFields, identityToPropagate } from "./author_snapshot";

const photo = { url: "u1", compressedUrl: "c1" };
const anna = { userType: "client", firstname: "Anna", lastname: "Clark", userProfileImage: photo, badgeXp: { sommelier: 0 } };

test("aucun des trois champs changé → null (présence, compteurs, badgeXp)", () => {
  assert.equal(identityToPropagate(anna, { ...anna, online: true, badgeXp: { sommelier: 20 } }), null);
  assert.equal(identityToPropagate(anna, { ...anna, userProfileImage: { ...photo } }), null); // par valeur, pas par référence
  assert.equal(identityToPropagate({ userType: "client" }, { userType: "client", firstname: "", userProfileImage: null }), null); // absent ≡ vide
});

test("prénom seul changé → identité complète à recopier", () => {
  assert.deepEqual(identityToPropagate(anna, { ...anna, firstname: "Anne" }), {
    firstname: "Anne", lastname: "Clark", userProfileImage: { url: "u1", compressedUrl: "c1" },
  });
});

test("photo changée : url seule ou compressedUrl seule", () => {
  assert.deepEqual(identityToPropagate(anna, { ...anna, userProfileImage: { ...photo, url: "u2" } })?.userProfileImage, { url: "u2", compressedUrl: "c1" });
  assert.deepEqual(identityToPropagate(anna, { ...anna, userProfileImage: { ...photo, compressedUrl: "c2" } })?.userProfileImage, { url: "u1", compressedUrl: "c2" });
  assert.equal(identityToPropagate(anna, { ...anna, userProfileImage: null })?.userProfileImage, null);
});

test("document créé ou supprimé → null", () => {
  assert.equal(identityToPropagate(undefined, anna), null);
  assert.equal(identityToPropagate(anna, undefined), null);
});

test("garde userType : seul un compte client propage", () => {
  assert.equal(identityToPropagate({ ...anna, userType: "pro" }, { ...anna, userType: "pro", firstname: "Cave" }), null);
  assert.equal(identityToPropagate({ ...anna, userType: undefined }, { ...anna, userType: undefined, firstname: "Anne" }), null);
  assert.notEqual(identityToPropagate(anna, { ...anna, firstname: "Anne" }), null);
});

test("copyFields : les trois champs sous le préfixe, rien d'autre", () => {
  const identity = { firstname: "Anne", lastname: "Clark", userProfileImage: { url: "u1", compressedUrl: null } };
  assert.deepEqual(copyFields("author", identity), {
    "author.firstname": "Anne", "author.lastname": "Clark", "author.userProfileImage": { url: "u1", compressedUrl: null },
  });
  assert.deepEqual(Object.keys(copyFields("sender", identity)), ["sender.firstname", "sender.lastname", "sender.userProfileImage"]);
});
