import { test } from "node:test";
import * as assert from "node:assert/strict";
import { badgeXpOf, sameBadgeXp, visitOf } from "./badge_xp";

const zeros = { sommelier: 0, explorateur: 0, fideles: 0 };

test("compteurs absents, négatifs, non entiers ou chaînes → 0 XP", () => {
  assert.deepEqual(badgeXpOf(undefined), zeros);
  assert.deepEqual(badgeXpOf({}), zeros);
  assert.deepEqual(badgeXpOf({ wineCount: -3, establishmentCount: 1.5, friendCount: "4" }), zeros);
});

test("barème : 20 XP par vin, 40 par établissement, 40 par ami (200 XP = un niveau)", () => {
  assert.equal(badgeXpOf({ wineCount: 1 }).sommelier, 20); // Débutant
  assert.equal(badgeXpOf({ wineCount: 10 }).sommelier, 200); // Confirmé
  assert.equal(badgeXpOf({ establishmentCount: 5 }).explorateur, 200); // Confirmé
  assert.equal(badgeXpOf({ friendCount: 20 }).fideles, 800); // Légende
});

test("sameBadgeXp : clé absente = 0, non-map = vide", () => {
  assert.equal(sameBadgeXp(undefined, zeros), true);
  assert.equal(sameBadgeXp({}, zeros), true);
  assert.equal(sameBadgeXp("x", zeros), true);
  assert.equal(sameBadgeXp({ sommelier: 20 }, { ...zeros, sommelier: 20 }), true);
  assert.equal(sameBadgeXp({ sommelier: 20 }, { ...zeros, sommelier: 40 }), false);
  assert.equal(sameBadgeXp(undefined, { ...zeros, fideles: 40 }), false);
});

test("visitOf : seul un post publié avec des ids valides compte", () => {
  assert.deepEqual(visitOf({ status: "published", authorId: "a", establishmentId: "e" }), { authorId: "a", establishmentId: "e" });
  assert.equal(visitOf({ status: "draft", authorId: "a", establishmentId: "e" }), null);
  assert.equal(visitOf({ status: "published", authorId: "a", establishmentId: "" }), null);
  assert.equal(visitOf({ status: "published", authorId: "a", establishmentId: "a/b" }), null);
  assert.equal(visitOf({ status: "published", establishmentId: "e" }), null);
  assert.equal(visitOf(null), null);
});
