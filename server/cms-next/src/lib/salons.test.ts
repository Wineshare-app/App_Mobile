import assert from "node:assert/strict";
import { test } from "node:test";
import { salonDocument, salonError, salonStatus, type Salon } from "./salons";

const salon: Salon = { name: "Salon", location: { lat: 48.8, lng: 2.3 }, startAt: new Date("2027-03-01T10:00:00Z"), endAt: new Date("2027-03-03T18:00:00Z") };

test("statut d'un salon selon la date", () => {
  assert.equal(salonStatus(salon, new Date("2027-02-01")), "upcoming");
  assert.equal(salonStatus(salon, new Date("2027-03-02")), "ongoing");
  assert.equal(salonStatus(salon, new Date("2027-04-01")), "past");
});

test("un salon sans position ou aux dates inversées est refusé", () => {
  assert.equal(salonError(salon), null);
  assert.notEqual(salonError({ ...salon, location: undefined }), null);
  assert.notEqual(salonError({ ...salon, endAt: salon.startAt }), null);
  assert.notEqual(salonError({ ...salon, ticketUrl: "http://x" }), null);
});

test("les lignes vides des exposants sont retirées", () => {
  assert.deepEqual(salonDocument({ ...salon, exhibitors: [" Domaine A ", ""] }).exhibitors, ["Domaine A"]);
});
