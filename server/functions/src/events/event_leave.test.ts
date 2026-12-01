import { test } from "node:test";
import * as assert from "node:assert/strict";
import { leaveRefusal } from "./event_leave";

const now = new Date("2026-11-10T10:00:00Z");
const future = new Date("2026-11-11T10:00:00Z");

test("leaveRefusal : inscrit et évènement à venir = permis", () => {
  assert.equal(leaveRefusal({ joined: true, startAt: future, now }), null);
});

test("leaveRefusal : refus si non inscrit, évènement commencé ou sans date", () => {
  assert.notEqual(leaveRefusal({ joined: false, startAt: future, now }), null);
  assert.notEqual(leaveRefusal({ joined: true, startAt: now, now }), null);
  assert.notEqual(leaveRefusal({ joined: true, startAt: new Date("2026-11-09T10:00:00Z"), now }), null);
  assert.notEqual(leaveRefusal({ joined: true, startAt: null, now }), null);
});
