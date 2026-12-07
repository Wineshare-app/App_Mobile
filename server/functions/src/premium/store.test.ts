import { test } from "node:test";
import * as assert from "node:assert/strict";
import { type firestore } from "firebase-admin";
import { type Subscription } from "./premium";
import { writeSubscription } from "./store";

type Doc = Record<string, unknown>;
interface Write { op: "set" | "update"; path: string; data: Doc; merge: boolean }

/** Faux Firestore : `set` remplace le document sauf avec `{ merge: true }`, `update` fusionne ; chaque écriture est aussi gardée telle quelle. */
function fakeStore() {
  const docs = new Map<string, Doc>();
  const writes: Write[] = [];
  const tx = {
    set: (ref: { path: string }, data: Doc, options?: { merge?: boolean }) => {
      const merge = options?.merge === true;
      writes.push({ op: "set", path: ref.path, data, merge });
      docs.set(ref.path, merge ? { ...docs.get(ref.path), ...data } : { ...data });
    },
    update: (ref: { path: string }, data: Doc) => {
      writes.push({ op: "update", path: ref.path, data, merge: true });
      docs.set(ref.path, { ...docs.get(ref.path), ...data });
    },
  };
  const write = (sub: Subscription) =>
    writeSubscription(tx as unknown as firestore.Transaction, { path: "users/uid1/metadata/subscription" } as firestore.DocumentReference, [{ ref: { path: "establishments/e1" } }] as unknown as firestore.QueryDocumentSnapshot[], sub);
  return { docs, writes, write };
}

const base: Subscription = { premium: true, premiumUntilMs: 1_700_000_000_000 + 86_400_000, willRenew: true, store: "APP_STORE", environment: "PRODUCTION", lastEventMs: 1_700_000_000_000, lastEventId: "evt-1" };
const expired: Subscription = { ...base, premium: false, premiumUntilMs: null, willRenew: false, lastEventMs: base.lastEventMs + 1, lastEventId: "evt-2" };
const SUB = "users/uid1/metadata/subscription";
const EST = "establishments/e1";

test("achat Fondateur : founder true sur l'abonnement et sur la fiche", () => {
  const s = fakeStore();
  s.write({ ...base, founder: true });
  assert.equal(s.docs.get(SUB)?.founder, true);
  assert.equal(s.docs.get(EST)?.founder, true);
  assert.equal(s.docs.get(EST)?.premium, true);
});

test("le badge survit à un évènement suivant non Fondateur (expiration) : abonnement ET fiche", () => {
  const s = fakeStore();
  s.write({ ...base, founder: true });
  s.write(expired);
  assert.equal(s.docs.get(SUB)?.premium, false);
  assert.equal(s.docs.get(SUB)?.founder, true); // set sans merge l'effacerait
  assert.equal(s.docs.get(EST)?.premium, false);
  assert.equal(s.docs.get(EST)?.founder, true);
});

test("un abonnement non Fondateur n'écrit JAMAIS founder, ni true ni false", () => {
  const s = fakeStore();
  s.write(base);
  s.write(expired);
  for (const w of s.writes) assert.equal("founder" in w.data, false, `${w.op} ${w.path}`);
});

test("l'abonnement est écrit en fusion et tous ses autres champs sont réécrits à chaque évènement", () => {
  const s = fakeStore();
  s.write(expired);
  const [set] = s.writes;
  assert.equal(set.merge, true);
  assert.deepEqual(Object.keys(set.data).sort(), ["environment", "lastEventId", "lastEventMs", "plan", "premium", "premiumUntil", "store", "willRenew"]);
});
