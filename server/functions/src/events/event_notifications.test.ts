import { test } from "node:test";
import * as assert from "node:assert/strict";
import { asDate, cancelledBody, dateChanged, formatEventRange, startsInFuture, updatedBody } from "./event_notifications";

const d = (iso: string) => new Date(iso);

test("dateChanged : seul le début ou la fin compte", () => {
  const base = { startAt: d("2026-06-13T17:00:00Z"), endAt: d("2026-06-13T20:00:00Z") };
  assert.equal(dateChanged(base, { ...base }), false); // registeredCount, titre… : rien à notifier
  assert.equal(dateChanged(base, { ...base, startAt: d("2026-06-13T18:00:00Z") }), true);
  assert.equal(dateChanged(base, { ...base, endAt: d("2026-06-13T21:00:00Z") }), true);
  assert.equal(dateChanged({ startAt: null, endAt: null }, { startAt: null, endAt: null }), false);
  assert.equal(dateChanged({ startAt: null, endAt: null }, base), true);
});

test("startsInFuture : un évènement commencé ou sans date n'est pas à venir", () => {
  const now = d("2026-06-13T12:00:00Z");
  assert.equal(startsInFuture(d("2026-06-13T17:00:00Z"), now), true);
  assert.equal(startsInFuture(d("2026-06-13T12:00:00Z"), now), false);
  assert.equal(startsInFuture(d("2026-06-01T17:00:00Z"), now), false);
  assert.equal(startsInFuture(null, now), false);
});

test("formatEventRange : heure de Paris, été comme hiver", () => {
  assert.equal(formatEventRange(d("2026-06-13T17:00:00Z"), d("2026-06-13T20:00:00Z")), "sam. 13 juin, 19h – 22h");
  assert.equal(formatEventRange(d("2026-01-17T18:00:00Z"), null), "sam. 17 janvier, 19h");
  assert.equal(formatEventRange(d("2026-06-13T16:30:00Z"), null), "sam. 13 juin, 18h30");
});

test("formatEventRange : fin le lendemain, minuit compris", () => {
  assert.equal(formatEventRange(d("2026-06-13T17:00:00Z"), d("2026-06-14T00:00:00Z")), "sam. 13 juin, 19h – dim. 14 juin, 2h");
  assert.equal(formatEventRange(d("2026-06-13T17:00:00Z"), d("2026-06-13T22:00:00Z")), "sam. 13 juin, 19h – dim. 14 juin, 0h");
});

test("corps des notifications", () => {
  assert.equal(cancelledBody("Soirée Bordeaux", 0), "« Soirée Bordeaux » est annulé.");
  assert.equal(cancelledBody("Soirée Bordeaux", 1), "« Soirée Bordeaux » est annulé. Votre point VIP vous a été recrédité.");
  assert.equal(cancelledBody("Soirée Bordeaux", 50), "« Soirée Bordeaux » est annulé. Vos 50 points VIP vous ont été recrédités.");
  assert.equal(updatedBody("Soirée Bordeaux", "sam. 13 juin, 19h – 22h"), "« Soirée Bordeaux » : nouvelle date, sam. 13 juin, 19h – 22h.");
});

test("asDate : Timestamp (duck-typing), Date, autre", () => {
  const ts = { toDate: () => d("2026-06-13T17:00:00Z") };
  assert.equal(asDate(ts)?.toISOString(), "2026-06-13T17:00:00.000Z");
  assert.equal(asDate(d("2026-06-13T17:00:00Z"))?.toISOString(), "2026-06-13T17:00:00.000Z");
  assert.equal(asDate(undefined), null);
  assert.equal(asDate("2026-06-13"), null);
});
