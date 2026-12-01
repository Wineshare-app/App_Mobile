import { test } from "node:test";
import * as assert from "node:assert/strict";
import { aggregateOf, noteOf, placeOf, sameAggregate, targetsOf } from "./rating";

const post = (extra: Record<string, unknown> = {}) => ({ establishmentId: "e1", status: "published", rating: 4, authorId: "u", likeCount: 0, ...extra });

test("noteOf : establishmentRating prioritaire, sinon rating dans ]0;5]", () => {
  assert.equal(noteOf(post({ establishmentRating: 5, rating: 1 })), 5);
  assert.equal(noteOf(post()), 4);
  assert.equal(noteOf(post({ rating: 4.5 })), 4.5);
});

test("noteOf : valeurs illisibles ignorées", () => {
  for (const v of [0, 6, 3.5, "4", null]) assert.equal(noteOf(post({ establishmentRating: v, rating: 2 })), 2, String(v));
  for (const r of [0, NaN, 7, "3", undefined]) assert.equal(noteOf(post({ rating: r })), null, String(r));
  assert.equal(noteOf(undefined), null);
});

test("placeOf : établissement valide d'une publication publiée", () => {
  assert.equal(placeOf(post()), "e1");
  assert.equal(placeOf(post({ status: "draft" })), null);
  assert.equal(placeOf(post({ establishmentId: "a/b" })), null);
  assert.equal(placeOf(undefined), null);
});

test("targetsOf : rien si ni lieu ni note ne changent", () => {
  const b = post();
  for (const extra of [{ likeCount: 3 }, { replyCount: 1 }, { author: { id: "x" } }, { hlsUrl: "u" }, { description: "d" }]) {
    assert.deepEqual(targetsOf(b, post(extra)), [], JSON.stringify(extra));
  }
  assert.deepEqual(targetsOf(post({ establishmentRating: 5 }), post({ establishmentRating: 5, rating: 2 })), []);
});

test("targetsOf : changement de note, création, suppression, statut, établissement", () => {
  assert.deepEqual(targetsOf(post(), post({ rating: 2 })), ["e1"]);
  assert.deepEqual(targetsOf(post(), post({ establishmentRating: 5 })), ["e1"]);
  assert.deepEqual(targetsOf(undefined, post()), ["e1"]);
  assert.deepEqual(targetsOf(post(), undefined), ["e1"]);
  assert.deepEqual(targetsOf(post(), post({ status: "hidden" })), ["e1"]);
  assert.deepEqual([...targetsOf(post(), post({ establishmentId: "e2" }))].sort(), ["e1", "e2"]);
});

test("aggregateOf : moyenne arrondie à 0,1, 0/0 sans note", () => {
  assert.deepEqual(aggregateOf([1, 5]), { rating: 3, reviewsCount: 2 });
  assert.deepEqual(aggregateOf([]), { rating: 0, reviewsCount: 0 });
  assert.deepEqual(aggregateOf([4, 4, 5]), { rating: 4.3, reviewsCount: 3 });
});

test("sameAggregate : champs absents = 0", () => {
  assert.equal(sameAggregate({ rating: 3, reviewsCount: 2 }, { rating: 3, reviewsCount: 2 }), true);
  assert.equal(sameAggregate({}, { rating: 0, reviewsCount: 0 }), true);
  assert.equal(sameAggregate({ rating: 4, reviewsCount: 2 }, { rating: 3, reviewsCount: 2 }), false);
});
