import { test } from "node:test";
import * as assert from "node:assert/strict";
import { FREE_QUOTA, exceedsQuota } from "./quota";

const item = (id: string, createTimeMs: number) => ({ id, createTimeMs });

test("la limite gratuite est de 3 (décision du 22/09)", () => {
  assert.equal(FREE_QUOTA, 3);
});

test("les trois plus anciens documents restent, le quatrième est en trop", () => {
  const items = [item("a", 1), item("b", 2), item("c", 3), item("d", 4)];
  assert.equal(exceedsQuota(items, "a"), false);
  assert.equal(exceedsQuota(items, "c"), false);
  assert.equal(exceedsQuota(items, "d"), true);
});

test("sous la limite, rien n'est en trop", () => {
  assert.equal(exceedsQuota([item("a", 1), item("b", 2), item("c", 3)], "c"), false);
});

test("l'ordre de la liste lue n'a pas d'importance : seul le moment de création compte", () => {
  const items = [item("d", 4), item("b", 2), item("a", 1), item("c", 3)];
  assert.equal(exceedsQuota(items, "d"), true);
  assert.equal(exceedsQuota(items, "a"), false);
});

test("des documents créés au même instant sont départagés par leur identifiant, de la même façon pour chaque lecteur", () => {
  const items = [item("z", 5), item("y", 5), item("x", 5), item("w", 5)];
  const kept = items.filter((i) => !exceedsQuota(items, i.id)).map((i) => i.id).sort();
  assert.deepEqual(kept, ["w", "x", "y"]);
  assert.equal(exceedsQuota([...items].reverse(), "z"), true);
});

test("cinq créations simultanées : exactement trois survivent, quel que soit le document qui juge", () => {
  const items = ["e1", "e2", "e3", "e4", "e5"].map((id, n) => item(id, 100 + n));
  assert.equal(items.filter((i) => !exceedsQuota(items, i.id)).length, 3);
});

test("un document déjà supprimé (évènement rejoué) n'est pas jugé", () => {
  assert.equal(exceedsQuota([item("a", 1), item("b", 2), item("c", 3), item("d", 4)], "gone"), false);
});

test("la limite se passe en paramètre", () => {
  const items = [item("a", 1), item("b", 2)];
  assert.equal(exceedsQuota(items, "b", 1), true);
  assert.equal(exceedsQuota(items, "a", 1), false);
});
