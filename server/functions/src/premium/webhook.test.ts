import { test } from "node:test";
import * as assert from "node:assert/strict";
import { webhookHandler } from "./webhook";
import { type AccountState, type Update } from "./premium";

const SECRET = "s3cret";
const T = 1_700_000_000_000;
const NOW = T + 1000;

const event = (over: Record<string, unknown> = {}) => ({
  api_version: "1.0",
  event: { id: "evt-1", type: "RENEWAL", app_user_id: "uid1", entitlement_ids: ["premium"], expiration_at_ms: T + 60_000, event_timestamp_ms: T, environment: "PRODUCTION", store: "APP_STORE", ...over },
});
const sandbox = { environment: "SANDBOX", store: "TEST_STORE" };

interface Opts {
  method?: string;
  auth?: string;
  body?: unknown;
  secret?: string;
  apply?: (u: Update) => Promise<boolean>;
  acceptSandbox?: () => Promise<boolean>;
  states?: Record<string, AccountState>;
  transferFails?: boolean;
}

/** Appelle le handler avec une requête et une réponse factices ; `applied` recueille les mises à jour reçues, `transfers` les comptes lus par chaque transaction de transfert. */
async function call(opts: Opts) {
  const applied: Update[] = [];
  const transfers: string[][] = [];
  const res = { code: 0, body: undefined as unknown, headers: {} as Record<string, string> };
  const response = {
    status(c: number) { res.code = c; return this; },
    set(k: string, v: string) { res.headers[k] = v; return this; },
    send(b: unknown) { res.body = b; return this; },
  };
  const request = { method: opts.method ?? "POST", body: "body" in opts ? opts.body : event(), get: (name: string) => (name.toLowerCase() === "authorization" ? ("auth" in opts ? opts.auth : SECRET) : undefined) };
  const handler = webhookHandler({
    secret: () => ("secret" in opts ? opts.secret : SECRET),
    apply: async (u) => { applied.push(u); return opts.apply ? opts.apply(u) : true; },
    acceptSandbox: opts.acceptSandbox ?? (async () => false),
    applyTransfer: async (uids, decideFrom) => {
      transfers.push(uids);
      if (opts.transferFails) throw new Error("transaction impossible");
      const decision = decideFrom(new Map(Object.entries(opts.states ?? {}).filter(([uid]) => uids.includes(uid))));
      applied.push(...decision.updates);
      return decision;
    },
    now: () => NOW,
  });
  await handler(request as any, response as any);
  return { res, applied, transfers };
}

test("hors POST : 405 avec l'en-tête Allow, rien d'écrit", async () => {
  for (const method of ["GET", "PUT", "DELETE", "OPTIONS"]) {
    const { res, applied } = await call({ method });
    assert.equal(res.code, 405, method);
    assert.equal(res.headers.Allow, "POST");
    assert.equal(applied.length, 0);
  }
});

test("en-tête incorrect ou absent : 401, rien d'écrit", async () => {
  for (const auth of ["nope", "", undefined]) {
    const { res, applied } = await call({ auth });
    assert.equal(res.code, 401, String(auth));
    assert.equal(applied.length, 0);
  }
});

test("secret non configuré : 401 même avec un en-tête vide, rien d'écrit", async () => {
  for (const secret of [undefined, "", " "]) {
    const { res, applied } = await call({ secret, auth: secret ?? "" });
    assert.equal(res.code, 401);
    assert.equal(applied.length, 0);
  }
});

test("le refus d'autorisation passe avant l'examen de la charge utile", async () => {
  assert.equal((await call({ auth: "nope", body: "n'importe quoi" })).res.code, 401);
});

test("charge utile sans évènement identifiable : 400, rien d'écrit", async () => {
  for (const body of [undefined, null, "x", {}, { event: {} }]) {
    const { res, applied } = await call({ body });
    assert.equal(res.code, 400);
    assert.equal(applied.length, 0);
  }
});

test("évènement traité : 200, mise à jour transmise à l'écriture", async () => {
  const { res, applied } = await call({});
  assert.equal(res.code, 200);
  assert.deepEqual(applied.map((u) => [u.uid, u.sub.premium, u.sub.lastEventId]), [["uid1", true, "evt-1"]]);
});

test("évènement ignoré volontairement (TEST, autre entitlement, type inconnu, facturation en défaut) : 200 sans écriture", async () => {
  for (const over of [{ type: "TEST" }, { entitlement_ids: ["gold"] }, { type: "WHATEVER" }, { type: "BILLING_ISSUE" }]) {
    const { res, applied } = await call({ body: event(over) });
    assert.equal(res.code, 200, JSON.stringify(over));
    assert.equal(applied.length, 0);
  }
});

test("octroi sans expiration valide et future : 200, rien d'écrit (échec fermé)", async () => {
  for (const expiration_at_ms of [null, undefined, T, T + 500]) {
    const { res, applied } = await call({ body: event({ expiration_at_ms }) });
    assert.equal(res.code, 200, String(expiration_at_ms));
    assert.equal(applied.length, 0, String(expiration_at_ms));
  }
});

test("évènement rejoué ou plus ancien (l'écriture le refuse) : 200", async () => {
  const { res, applied } = await call({ apply: async () => false });
  assert.equal(res.code, 200);
  assert.equal(applied.length, 1);
});

test("SANDBOX et TEST_STORE : ignorés par défaut (200, rien d'écrit), traités si revenuecat.acceptSandbox est vrai", async () => {
  for (const over of [sandbox, { environment: "SANDBOX" }, { store: "TEST_STORE" }]) {
    const closed = await call({ body: event(over), acceptSandbox: async () => false });
    assert.equal(closed.res.code, 200, JSON.stringify(over));
    assert.equal(closed.applied.length, 0, JSON.stringify(over));
    const open = await call({ body: event(over), acceptSandbox: async () => true });
    assert.equal(open.res.code, 200);
    assert.deepEqual(open.applied.map((u) => [u.uid, u.sub.premium, u.sub.environment]), [["uid1", true, over.environment ?? "PRODUCTION"]], JSON.stringify(over));
  }
});

test("un évènement de production passe même si le drapeau est fermé", async () => {
  const { applied } = await call({ acceptSandbox: async () => false });
  assert.equal(applied.length, 1);
});

test("lecture du drapeau impossible : 500 (RevenueCat réessaie), rien d'écrit", async () => {
  const { res, applied } = await call({ acceptSandbox: async () => { throw new Error("config illisible"); } });
  assert.equal(res.code, 500);
  assert.equal(applied.length, 0);
});

const OLDER = { lastEventMs: T - 5000, lastEventId: "evt-0" };
const transferEvent = (over: Record<string, unknown> = {}) => event({ type: "TRANSFER", app_user_id: undefined, expiration_at_ms: undefined, transferred_from: ["old", "$RCAnonymousID:x"], transferred_to: ["new"], ...over });

test("transfert : lecture des sources, révocation et octroi dans une même transaction ; le bénéficiaire reçoit la durée de la source", async () => {
  const { res, applied, transfers } = await call({ body: transferEvent(), states: { old: { last: OLDER, premiumUntilMs: T + 50_000 } } });
  assert.equal(res.code, 200);
  assert.deepEqual(transfers, [["old", "new"]]);
  assert.deepEqual(applied.map((u) => [u.uid, u.sub.premium, u.sub.premiumUntilMs, u.sub.willRenew]), [["old", false, null, false], ["new", true, T + 50_000, false]]);
});

test("transfert dont la source est plus récente, non Premium, anonyme ou déjà traitée : personne ne gagne", async () => {
  const cases: Array<[Record<string, unknown>, Record<string, AccountState>, string[]]> = [
    [{}, { old: { last: { lastEventMs: T + 1, lastEventId: "evt-9" }, premiumUntilMs: T + 50_000 } }, []],
    [{}, { old: { last: OLDER, premiumUntilMs: null } }, ["old"]],
    [{ transferred_from: ["$RCAnonymousID:x"] }, {}, []],
    [{}, { old: { last: { lastEventMs: T, lastEventId: "evt-1" }, premiumUntilMs: T + 50_000 } }, []],
  ];
  for (const [over, states, revoked] of cases) {
    const { res, applied } = await call({ body: transferEvent(over), states });
    assert.equal(res.code, 200);
    assert.deepEqual(applied.map((u) => [u.uid, u.sub.premium]), revoked.map((uid) => [uid, false]), JSON.stringify(over) + JSON.stringify(states));
  }
});

test("transfert : la transaction n'est ouverte que pour un transfert, jamais pour un autre évènement ni un transfert sans compte utilisable", async () => {
  assert.deepEqual((await call({})).transfers, []);
  assert.deepEqual((await call({ body: transferEvent({ transferred_from: ["$RCAnonymousID:x"], transferred_to: [] }) })).transfers, []);
  assert.deepEqual((await call({ body: transferEvent({ entitlement_ids: ["gold"] }) })).transfers, []);
});

test("transfert : échec de la transaction, 500 (RevenueCat réessaie), rien n'est accordé", async () => {
  const { res, applied } = await call({ body: transferEvent(), states: { old: { last: OLDER, premiumUntilMs: T + 50_000 } }, transferFails: true });
  assert.equal(res.code, 500);
  assert.equal(applied.length, 0);
});

test("erreur d'écriture : 500 (RevenueCat réessaie)", async () => {
  const { res } = await call({ apply: async () => { throw new Error("firestore indisponible"); } });
  assert.equal(res.code, 500);
  assert.doesNotMatch(JSON.stringify(res.body), /firestore indisponible/); // pas de détail interne dans la réponse
});

test("achat de la formule Fondateur : founder true transmis à l'écriture ; Standard ou product_id absent : clé absente", async () => {
  const founder = await call({ body: event({ type: "INITIAL_PURCHASE", product_id: "wineshare_fondateur:base" }) });
  assert.equal(founder.res.code, 200);
  assert.deepEqual(founder.applied.map((u) => [u.uid, u.sub.premium, u.sub.founder]), [["uid1", true, true]]);
  for (const over of [{ product_id: "wineshare_standard" }, {}]) {
    const { applied } = await call({ body: event(over) });
    assert.equal(applied.length, 1);
    assert.equal("founder" in applied[0].sub, false, JSON.stringify(over));
  }
});

test("renouvellement Fondateur : founder true ; expiration d'un Fondateur : plus Premium mais founder non écrit", async () => {
  const renewal = await call({ body: event({ type: "RENEWAL", product_id: "wineshare_fondateur" }) });
  assert.equal(renewal.applied[0].sub.founder, true);
  const expiration = await call({ body: event({ type: "EXPIRATION", product_id: "wineshare_fondateur", expiration_at_ms: T - 1 }) });
  assert.equal(expiration.res.code, 200);
  assert.equal(expiration.applied[0].sub.premium, false);
  assert.equal("founder" in expiration.applied[0].sub, false);
});

test("transfert d'un abonnement Fondateur : ni la source ni le bénéficiaire ne reçoivent founder", async () => {
  const { applied } = await call({ body: transferEvent({ product_id: "wineshare_fondateur" }), states: { old: { last: OLDER, premiumUntilMs: T + 50_000 } } });
  assert.deepEqual(applied.map((u) => [u.uid, u.sub.premium]), [["old", false], ["new", true]]);
  for (const u of applied) assert.equal("founder" in u.sub, false, u.uid);
});
