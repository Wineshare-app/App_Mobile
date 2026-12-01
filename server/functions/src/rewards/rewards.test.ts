import { test } from "node:test";
import * as assert from "node:assert/strict";
import { REWARDS, capOf, milestoneRewards, newReferredByCode, parisDay, referralRewardOf, tastingRewardOf } from "./rewards";

test("barème provisoire : valeurs des maquettes p-057, p-069 et p-070", () => {
  assert.deepEqual(REWARDS, {
    establishments: { threshold: 10, points: 50 },
    glasses: { threshold: 25, points: 100 },
    referral: { points: 100, max: 20 },
    tasting: { points: 10, maxPerDay: 10 },
  });
});

test("plafonds PROVISOIRES (20/10, choix de l'assistant, à valider avec le barème) : 10 dégustations par jour, 20 filleuls par parrain", () => {
  assert.equal(REWARDS.tasting.maxPerDay, 10);
  assert.equal(REWARDS.referral.max, 20);
});

test("parisDay : le jour change à minuit heure de Paris, été comme hiver", () => {
  assert.equal(parisDay(new Date("2026-10-20T10:00:00Z")), "2026-10-20");
  assert.equal(parisDay(new Date("2026-10-20T21:59:59Z")), "2026-10-20"); // 23:59:59 à Paris (heure d'été)
  assert.equal(parisDay(new Date("2026-10-20T22:00:00Z")), "2026-10-21"); // minuit à Paris
  assert.equal(parisDay(new Date("2026-01-15T22:59:59Z")), "2026-01-15"); // 23:59:59 à Paris (heure d'hiver)
  assert.equal(parisDay(new Date("2026-01-15T23:00:00Z")), "2026-01-16"); // minuit à Paris
});

test("capOf : une dégustation est plafonnée par jour, un filleul pour toute la vie du parrain, un jalon jamais", () => {
  const now = new Date("2026-10-20T10:00:00Z");
  const tasting = tastingRewardOf("p1", { status: "published", authorId: "u1" });
  assert.ok(tasting);
  assert.deepEqual(capOf(tasting.reward, now), { counterId: "tasting-2026-10-20", max: 10 });
  assert.deepEqual(capOf(tasting.reward, new Date("2026-10-20T23:00:00Z")), { counterId: "tasting-2026-10-21", max: 10 }, "un nouveau jour, un nouveau compteur");
  assert.deepEqual(capOf(referralRewardOf("u2"), now), { counterId: "referral", max: 20 });
  for (const milestone of milestoneRewards({ establishmentCount: 9, wineCount: 24 }, { establishmentCount: 10, wineCount: 25 })) {
    assert.equal(capOf(milestone, now), undefined, milestone.id);
  }
});

test("jalon établissements : franchi à 10, avec la modale p-069", () => {
  assert.deepEqual(milestoneRewards({ establishmentCount: 9 }, { establishmentCount: 10 }), [
    { id: "establishments-10", kind: "establishments", points: 50, count: 10, modal: true },
  ]);
});

test("jalon verres (25 vins distincts, en attendant la définition d'un verre) : modale p-070", () => {
  assert.deepEqual(milestoneRewards({ wineCount: 24 }, { wineCount: 25 }), [
    { id: "glasses-25", kind: "glasses", points: 100, count: 25, modal: true },
  ]);
});

test("un jalon n'est tenté qu'à son franchissement, pas à chaque écriture au-dessus", () => {
  assert.deepEqual(milestoneRewards({ establishmentCount: 10 }, { establishmentCount: 11 }), []);
  assert.deepEqual(milestoneRewards({ establishmentCount: 12 }, { establishmentCount: 12 }), []);
  assert.deepEqual(milestoneRewards({ wineCount: 30 }, { wineCount: 30, friendCount: 1 }), []);
});

test("un saut qui dépasse le seuil le franchit une seule fois ; les deux jalons peuvent tomber ensemble", () => {
  assert.equal(milestoneRewards({ wineCount: 3 }, { wineCount: 40 }).length, 1);
  const both = milestoneRewards({ establishmentCount: 9, wineCount: 24 }, { establishmentCount: 10, wineCount: 25 });
  assert.deepEqual(both.map((r) => r.id).sort(), ["establishments-10", "glasses-25"]);
});

test("compteur qui baisse, absent, négatif ou mal typé : rien", () => {
  assert.deepEqual(milestoneRewards({ establishmentCount: 10 }, { establishmentCount: 9 }), []);
  assert.deepEqual(milestoneRewards(undefined, undefined), []);
  assert.deepEqual(milestoneRewards({}, { establishmentCount: "10" }), []);
  assert.deepEqual(milestoneRewards({}, { establishmentCount: 10.5 }), []);
  assert.deepEqual(milestoneRewards({}, { wineCount: -25 }), []);
});

test("compte créé directement au-dessus du seuil (avant absent) : franchi depuis 0", () => {
  assert.deepEqual(milestoneRewards(undefined, { establishmentCount: 12 }).map((r) => r.id), ["establishments-10"]);
});

test("parrainage : le code n'est pris en compte que la première fois qu'il est posé", () => {
  assert.equal(newReferredByCode({}, { referredByCode: "ABC234" }), "ABC234");
  assert.equal(newReferredByCode(undefined, { referredByCode: "ABC234" }), "ABC234");
  assert.equal(newReferredByCode({ referredByCode: "ABC234" }, { referredByCode: "XYZ789" }), null);
  assert.equal(newReferredByCode({ referredByCode: "ABC234" }, { referredByCode: "ABC234" }), null);
  assert.equal(newReferredByCode({}, {}), null);
  assert.equal(newReferredByCode({}, { referredByCode: "" }), null);
  assert.equal(newReferredByCode({}, { referredByCode: "a/b" }), null);
  assert.equal(newReferredByCode({}, { referredByCode: 42 }), null);
});

test("parrainage : +100, un seul crédit par filleul, sans modale (aucune maquette)", () => {
  assert.deepEqual(referralRewardOf("filleul1"), { id: "referral-filleul1", kind: "referral", points: 100, modal: false });
});

test("dégustation : +10 pour un post publié, un seul crédit par post, sans modale", () => {
  assert.deepEqual(tastingRewardOf("p1", { status: "published", authorId: "u1" }), {
    authorId: "u1",
    reward: { id: "tasting-p1", kind: "tasting", points: 10, modal: false },
  });
  assert.equal(tastingRewardOf("p1", { status: "draft", authorId: "u1" }), null);
  assert.equal(tastingRewardOf("p1", { status: "published" }), null);
  assert.equal(tastingRewardOf("p1", { status: "published", authorId: "a/b" }), null);
  assert.equal(tastingRewardOf("", { status: "published", authorId: "u1" }), null);
  assert.equal(tastingRewardOf("p1", null), null);
});
