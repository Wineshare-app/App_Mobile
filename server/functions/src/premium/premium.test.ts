import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type AccountState, decide, decideTransfer, founderField, inheritedUntil, isStale, parseEvent, shouldProcess, transferAccountsOf } from "./premium";

const T = 1_700_000_000_000;
const NOW = T + 1000; // l'instant de livraison, un peu après l'évènement
const DAY = 86_400_000;

/** Un évènement RevenueCat minimal, porteur de l'entitlement `premium`. */
const raw = (over: Record<string, unknown> = {}) => ({
  id: "evt-1",
  type: "INITIAL_PURCHASE",
  app_user_id: "uid1",
  entitlement_ids: ["premium"],
  expiration_at_ms: T + 30 * DAY,
  event_timestamp_ms: T,
  environment: "PRODUCTION",
  store: "APP_STORE",
  ...over,
});
const eventOf = (over: Record<string, unknown> = {}) => {
  const event = parseEvent({ api_version: "1.0", event: raw(over) });
  assert.ok(event);
  return event;
};
const run = (over: Record<string, unknown> = {}, now = NOW) => decide(eventOf(over), now);
const plan = (over: Record<string, unknown> = {}) => run(over).updates;

const sub = (over: Record<string, unknown> = {}) => ({ premium: true, premiumUntilMs: T + 30 * DAY, willRenew: true, store: "APP_STORE", environment: "PRODUCTION", lastEventMs: T, lastEventId: "evt-1", ...over });

test("parseEvent : refuse ce qui n'est pas un évènement identifiable et daté", () => {
  assert.ok(parseEvent({ event: raw() }));
  for (const body of [null, undefined, "x", 42, [], {}, { event: null }, { event: "x" }]) assert.equal(parseEvent(body), null);
  for (const key of ["id", "type", "event_timestamp_ms"]) assert.equal(parseEvent({ event: raw({ [key]: undefined }) }), null, key);
  assert.equal(parseEvent({ event: raw({ id: "" }) }), null);
  assert.equal(parseEvent({ event: raw({ event_timestamp_ms: "123" }) }), null);
  assert.equal(parseEvent({ event: raw({ event_timestamp_ms: Infinity }) }), null);
});

test("achat, renouvellement, reprise, changement de produit, prolongation, octroi temporaire : Premium jusqu'à l'expiration", () => {
  for (const type of ["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "SUBSCRIPTION_EXTENDED", "TEMPORARY_ENTITLEMENT_GRANT"]) {
    assert.deepEqual(plan({ type, id: `e-${type}` }), [{ uid: "uid1", sub: sub({ lastEventId: `e-${type}` }) }], type);
  }
});

test("résiliation : reste Premium jusqu'à l'expiration, renouvellement coupé", () => {
  assert.deepEqual(plan({ type: "CANCELLATION" }), [{ uid: "uid1", sub: sub({ willRenew: false }) }]);
});

test("résiliation dont l'expiration est échue, absente ou illisible (remboursement) : plus Premium", () => {
  for (const expiration_at_ms of [T, NOW, T - DAY, null, undefined, "x"]) {
    assert.deepEqual(plan({ type: "CANCELLATION", expiration_at_ms }), [{ uid: "uid1", sub: sub({ premium: false, premiumUntilMs: null, willRenew: false }) }], String(expiration_at_ms));
  }
});

test("expiration : plus Premium, ni date ni renouvellement", () => {
  assert.deepEqual(plan({ type: "EXPIRATION" }), [{ uid: "uid1", sub: sub({ premium: false, premiumUntilMs: null, willRenew: false }) }]);
});

test("un octroi sans expiration valide et future n'accorde JAMAIS Premium : rien d'écrit, motif journalisé", () => {
  for (const type of ["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "SUBSCRIPTION_EXTENDED", "TEMPORARY_ENTITLEMENT_GRANT"]) {
    for (const expiration_at_ms of [null, undefined, "x", NaN, Infinity, 0, T - DAY, T, T + 500, NOW]) {
      const { updates, refused } = run({ type, expiration_at_ms });
      assert.deepEqual(updates, [], `${type} ${String(expiration_at_ms)}`);
      assert.equal(refused.length, 1, `${type} ${String(expiration_at_ms)}`);
    }
  }
  assert.equal(plan({ expiration_at_ms: NOW + 1 }).length, 1); // à une milliseconde près : futur
});

test("magasin et environnement absents : null", () => {
  const [u] = plan({ store: undefined, environment: 3 });
  assert.equal(u.sub.store, null);
  assert.equal(u.sub.environment, null);
});

test("facturation en défaut, pause, TEST et types inconnus : aucune écriture", () => {
  for (const type of ["BILLING_ISSUE", "SUBSCRIPTION_PAUSED", "TEST", "NON_RENEWING_PURCHASE", "INVOICE_ISSUANCE", "WHATEVER", "renewal"]) {
    assert.deepEqual(run({ type }), { updates: [], refused: [] }, type);
  }
});

test("seul l'entitlement `premium` compte", () => {
  for (const entitlement_ids of [["gold"], [], null, undefined, "premium"]) assert.deepEqual(plan({ entitlement_ids }), []);
  assert.equal(plan({ entitlement_ids: ["gold", "premium"] }).length, 1);
});

const FROM_UNTIL = T + 10 * DAY;
const transfer = { type: "TRANSFER", app_user_id: undefined, transferred_from: ["old1"], transferred_to: ["new1"], expiration_at_ms: undefined };
const OLDER = { lastEventMs: T - 5000, lastEventId: "evt-0" };
/** États lus dans la transaction : par défaut, une source encore Premium jusqu'à FROM_UNTIL, dont le dernier évènement est plus ancien. */
const states = (over: Record<string, Partial<AccountState> | undefined> = {}) =>
  new Map<string, AccountState>(Object.entries({ old1: {}, ...over }).filter(([, v]) => v != null).map(([uid, v]) => [uid, { last: OLDER, premiumUntilMs: FROM_UNTIL, ...v }]));
const transferRun = (over: Record<string, unknown> = {}, st = states()) => decideTransfer(eventOf({ ...transfer, ...over }), NOW, st);
const revoked = (uid: string) => ({ uid, sub: sub({ premium: false, premiumUntilMs: null, willRenew: false }) });
const granted = (uid: string, until = FROM_UNTIL) => ({ uid, sub: sub({ premiumUntilMs: until, willRenew: false }) });

test("transfert nominal : la source est révoquée et le bénéficiaire reçoit sa durée restante, sans renouvellement", () => {
  assert.deepEqual(transferRun(), { updates: [revoked("old1"), granted("new1")], refused: [] });
});

test("transfert : la date de l'évènement ne compte pas ; deux bénéficiaires reçoivent la même durée", () => {
  const out = transferRun({ expiration_at_ms: T + 99 * DAY, transferred_to: ["new1", "new2"] });
  assert.deepEqual(out, { updates: [revoked("old1"), granted("new1"), granted("new2")], refused: [] });
});

test("transfert de plusieurs sources : la durée la plus lointaine parmi celles réellement révoquées et encore Premium", () => {
  const st = states({ a: { premiumUntilMs: T + 5 * DAY }, b: { premiumUntilMs: T + 9 * DAY }, c: { premiumUntilMs: T - DAY }, d: { premiumUntilMs: T + 40 * DAY, last: { lastEventMs: T + 1, lastEventId: "evt-9" } } });
  const out = transferRun({ transferred_from: ["a", "b", "c", "d"] }, st);
  assert.deepEqual(out.updates.map((u) => [u.uid, u.sub.premium, u.sub.premiumUntilMs]), [["a", false, null], ["b", false, null], ["c", false, null], ["new1", true, T + 9 * DAY]]); // d, plus récente que l'évènement : écartée, sa durée ne compte pas
  assert.equal(out.refused.length, 1);
});

test("source plus récente que l'évènement (révocation écartée) : personne ne gagne, motif journalisé", () => {
  for (const last of [{ lastEventMs: T + 1, lastEventId: "evt-9" }, { lastEventMs: T + 1000 * DAY, lastEventId: "evt-9" }]) {
    const out = transferRun({}, states({ old1: { last } }));
    assert.deepEqual(out.updates, []);
    assert.ok(out.refused.length >= 1);
  }
});

test("source non Premium, sans abonnement ou échue : elle est révoquée, mais personne ne gagne", () => {
  for (const st of [states({ old1: { premiumUntilMs: null } }), states({ old1: { premiumUntilMs: T } }), states({ old1: { premiumUntilMs: NOW } }), states({ old1: undefined }), states({ old1: { last: null, premiumUntilMs: null } })]) {
    const out = transferRun({}, st);
    assert.deepEqual(out.updates, [revoked("old1")]);
    assert.equal(out.refused.length, 1);
  }
});

test("rejeu du même évènement (id déjà traité sur les sources) : aucune écriture, bénéficiaire non recrédité", () => {
  const out = transferRun({}, states({ old1: { last: { lastEventMs: T, lastEventId: "evt-1" } } }));
  assert.deepEqual(out.updates, []);
  assert.ok(out.refused.length >= 1);
});

test("bénéficiaire déjà passé à un évènement plus récent ou déjà crédité par celui-ci : écarté, les autres sont servis", () => {
  const out = transferRun({ transferred_to: ["new1", "new2", "new3"] }, states({ new1: { last: { lastEventMs: T + 1, lastEventId: "evt-9" }, premiumUntilMs: null }, new2: { last: { lastEventMs: T, lastEventId: "evt-1" }, premiumUntilMs: null } }));
  assert.deepEqual(out.updates, [revoked("old1"), granted("new3")]);
});

test("source anonyme ou inutilisable : personne ne gagne, motif journalisé", () => {
  const out = transferRun({ transferred_from: ["$RCAnonymousID:abc", "a/b"] }, states({ "$RCAnonymousID:abc": { premiumUntilMs: FROM_UNTIL } }));
  assert.deepEqual(out.updates, []);
  assert.equal(out.refused.length, 1);
  const mixed = transferRun({ transferred_from: ["$RCAnonymousID:abc", "old1"] });
  assert.deepEqual(mixed.updates, [revoked("old1"), granted("new1")]);
});

test("transfert : un compte cité des deux côtés n'est pas révoqué ; sans bénéficiaire utilisable, seules les sources sont révoquées", () => {
  const out = transferRun({ transferred_from: ["old1", "b"], transferred_to: ["b"] }, states({ b: { premiumUntilMs: T + 99 * DAY } }));
  assert.deepEqual(out.updates, [revoked("old1"), granted("b")]); // la durée vient de old1, pas de b
  assert.deepEqual(transferRun({ transferred_to: ["$RCAnonymousID:x", "a/b"] }), { updates: [revoked("old1")], refused: [] });
  assert.deepEqual(transferRun({ transferred_from: null, transferred_to: null }, new Map()), { updates: [], refused: [] });
  assert.deepEqual(transferRun({ transferred_from: "a", transferred_to: "b" }, new Map()), { updates: [], refused: [] });
});

test("transfert hors entitlement `premium` : aucun effet", () => {
  assert.deepEqual(transferRun({ entitlement_ids: ["gold"] }), { updates: [], refused: [] });
  assert.deepEqual(transferRun({ entitlement_ids: null }), { updates: [], refused: [] });
});

test("transferAccountsOf : sources et bénéficiaires utilisables, sans doublon ; vide hors transfert ou hors entitlement", () => {
  assert.deepEqual(transferAccountsOf(eventOf({ ...transfer, transferred_from: ["a", "$RCAnonymousID:x", "a", "b/c", "d"], transferred_to: ["d", "e"] })), ["a", "d", "e"]);
  assert.deepEqual(transferAccountsOf(eventOf({ ...transfer, transferred_from: null, transferred_to: null })), []);
  assert.deepEqual(transferAccountsOf(eventOf({ type: "RENEWAL", transferred_from: ["a"], transferred_to: ["b"] })), []);
  assert.deepEqual(transferAccountsOf(eventOf({ ...transfer, entitlement_ids: ["gold"] })), []);
});

test("identifiant de compte inutilisable (anonyme RevenueCat, vide, chemin) : écarté", () => {
  for (const id of ["$RCAnonymousID:abc123", "", "a/b", "..", ".", "x".repeat(129), 42, null, undefined]) assert.deepEqual(plan({ app_user_id: id }), [], String(id));
  assert.equal(plan({ app_user_id: "AbC_12-xyz" }).length, 1);
});

test("shouldProcess : SANDBOX et TEST_STORE ne passent que si acceptSandbox est vrai ; la production passe toujours", () => {
  const e = (over: Record<string, unknown>) => eventOf(over);
  assert.equal(shouldProcess(e({}), false), true);
  assert.equal(shouldProcess(e({ environment: "SANDBOX" }), false), false);
  assert.equal(shouldProcess(e({ environment: "sandbox" }), false), false);
  assert.equal(shouldProcess(e({ store: "TEST_STORE" }), false), false);
  assert.equal(shouldProcess(e({ environment: "SANDBOX", store: "TEST_STORE" }), false), false);
  assert.equal(shouldProcess(e({ environment: "PRODUCTION", store: "TEST_STORE" }), false), false); // le Test Store n'est jamais de la production
  assert.equal(shouldProcess(e({ environment: "SANDBOX" }), true), true);
  assert.equal(shouldProcess(e({ store: "TEST_STORE" }), true), true);
  assert.equal(shouldProcess(e({}), true), true);
});

test("l'environnement et le magasin d'un évènement accepté restent dans l'état d'abonnement", () => {
  const [u] = plan({ environment: "SANDBOX", store: "TEST_STORE" });
  assert.deepEqual([u.sub.environment, u.sub.store], ["SANDBOX", "TEST_STORE"]);
});

test("isStale : premier évènement, plus récent, plus ancien, rejeu", () => {
  const at = (ms: number, id: string) => plan({ event_timestamp_ms: ms, id })[0].sub;
  assert.equal(isStale(null, at(T, "e1")), false);
  assert.equal(isStale({ lastEventMs: T, lastEventId: "e1" }, at(T + 1, "e2")), false);
  assert.equal(isStale({ lastEventMs: T, lastEventId: "e1" }, at(T - 1, "e0")), true);
  assert.equal(isStale({ lastEventMs: T, lastEventId: "e1" }, at(T, "e1")), true); // rejeu
  assert.equal(isStale({ lastEventMs: T, lastEventId: "e1" }, at(T, "e2")), false); // même milliseconde, autre évènement
  assert.equal(isStale({ lastEventMs: T + 5, lastEventId: "e9" }, at(T, "e1")), true); // rejeu d'un évènement ancien
});

// Une fiche créée APRÈS l'achat : le webhook ne recopie l'abonnement que sur les fiches qui existent à l'évènement.
test("inheritedUntil : un compte Premium avec une fin future donne sa fin à la fiche", () => {
  assert.equal(inheritedUntil(true, NOW + DAY, NOW), NOW + DAY);
});

test("inheritedUntil : pas Premium, expiré, sans fin ou fin illisible : rien (échec fermé, comme decide)", () => {
  assert.equal(inheritedUntil(false, NOW + DAY, NOW), null);
  assert.equal(inheritedUntil(undefined, NOW + DAY, NOW), null);
  assert.equal(inheritedUntil("true", NOW + DAY, NOW), null);
  assert.equal(inheritedUntil(true, NOW - 1, NOW), null);
  assert.equal(inheritedUntil(true, NOW, NOW), null);
  assert.equal(inheritedUntil(true, null, NOW), null);
  assert.equal(inheritedUntil(true, undefined, NOW), null);
  assert.equal(inheritedUntil(true, "demain", NOW), null);
  assert.equal(inheritedUntil(true, Number.NaN, NOW), null);
});

// Formule Fondateur : badge « Établissement fondateur » à vie, posé par un octroi dont le product_id commence par « wineshare_fondateur ».
const GRANT_TYPES = ["INITIAL_PURCHASE", "RENEWAL", "UNCANCELLATION", "PRODUCT_CHANGE", "SUBSCRIPTION_EXTENDED", "TEMPORARY_ENTITLEMENT_GRANT"];
const FOUNDER = "wineshare_fondateur";

test("achat, renouvellement et autres octrois de la formule Fondateur : Premium ET founder true", () => {
  for (const type of GRANT_TYPES) {
    assert.deepEqual(plan({ type, id: `e-${type}`, product_id: FOUNDER }), [{ uid: "uid1", sub: sub({ lastEventId: `e-${type}`, founder: true }) }], type);
  }
});

test("formule Standard : Premium sans founder (la clé est absente, jamais false)", () => {
  for (const product_id of ["wineshare_standard", "wineshare_annual"]) {
    const [u] = plan({ product_id });
    assert.deepEqual(u.sub, sub());
    assert.equal("founder" in u.sub, false, product_id);
  }
});

test("product_id absent, vide ou illisible : pas de founder, Premium accordé comme avant", () => {
  for (const product_id of [undefined, null, "", 42, {}, [FOUNDER]]) {
    const [u] = plan({ product_id });
    assert.deepEqual(u.sub, sub(), String(product_id));
    assert.equal("founder" in u.sub, false, String(product_id));
  }
});

test("détection par préfixe : format Google « productId:basePlanId », autre durée, Test Store ; ni sous-chaîne ni casse différente", () => {
  for (const product_id of ["wineshare_fondateur:base", "wineshare_fondateur:p1m", "wineshare_fondateur_annual", "wineshare_fondateur"]) {
    assert.equal(plan({ product_id })[0].sub.founder, true, product_id);
  }
  for (const product_id of ["pro_wineshare_fondateur", " wineshare_fondateur", "WINESHARE_PRO_FOUNDER_MONTHLY", "wineshare_fondate", "wineshare_standard:founder"]) {
    assert.equal("founder" in plan({ product_id })[0].sub, false, product_id);
  }
});

test("expiration d'un Fondateur : plus Premium, founder NON écrit (le badge reste, à vie) ; résiliation : idem", () => {
  assert.deepEqual(plan({ type: "EXPIRATION", product_id: FOUNDER }), [{ uid: "uid1", sub: sub({ premium: false, premiumUntilMs: null, willRenew: false }) }]);
  assert.deepEqual(plan({ type: "CANCELLATION", product_id: FOUNDER }), [{ uid: "uid1", sub: sub({ willRenew: false }) }]);
  assert.deepEqual(plan({ type: "CANCELLATION", product_id: FOUNDER, expiration_at_ms: null }), [{ uid: "uid1", sub: sub({ premium: false, premiumUntilMs: null, willRenew: false }) }]);
});

test("changement de produit vers le Standard : founder non écrit (jamais remis à false)", () => {
  assert.equal("founder" in plan({ type: "PRODUCT_CHANGE", product_id: "wineshare_annual" })[0].sub, false);
});

test("octroi Fondateur sans expiration future : rien d'accordé, donc pas de badge", () => {
  const { updates, refused } = run({ product_id: FOUNDER, expiration_at_ms: T });
  assert.deepEqual(updates, []);
  assert.equal(refused.length, 1);
});

test("transfert : le bénéficiaire ne reçoit PAS le badge (même si l'évènement porte un product_id Fondateur), la source ne perd rien", () => {
  const out = transferRun({ product_id: FOUNDER });
  assert.deepEqual(out, { updates: [revoked("old1"), granted("new1")], refused: [] });
  for (const u of out.updates) assert.equal("founder" in u.sub, false, u.uid);
});

test("founderField : { founder: true } seulement pour true ; jamais false", () => {
  assert.deepEqual(founderField(true), { founder: true });
  for (const v of [false, undefined, null, "true", 1, {}]) assert.deepEqual(founderField(v), {}, String(v));
});
