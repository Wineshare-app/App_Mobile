import { test } from "node:test";
import * as assert from "node:assert/strict";
import { clientIp, type Consume, consumeAt, decide, DEFAULT_LIMITS, hashIp, limiter, MAX_LOCAL_KEYS, WINDOW_MS } from "./rate_limit";

const T = 1_700_000_040_000; // début d'une minute
const IP = "203.0.113.7";

const raw = (forwarded?: string, remoteAddress?: string) => ({ get: (name: string) => (name.toLowerCase() === "x-forwarded-for" ? forwarded : undefined), socket: { remoteAddress } }) as any;
const auth = (uid: string) => ({ uid, token: {} }) as any;

/** Compteur factice : note chaque (document, plafond) demandé et répond `answer` (ou lève, si c'est une fonction qui lève). */
function counter(answer: boolean | (() => never) = true) {
  const asked: Array<[string, number]> = [];
  const consume: Consume = async (docId, limit) => {
    asked.push([docId, limit]);
    return typeof answer === "function" ? answer() : answer;
  };
  return { asked, consume };
}

const callableLimiter = (consume: Consume) => limiter(consume).callable;
const requestLimiter = (consume: Consume) => limiter(consume).request;

/**
 * Document factice : `update` et `create` conditionnels comme Firestore (codes gRPC 9, 5 et 6).
 * `beforeWrite` joue un autre appelant qui écrit entre la lecture et l'écriture.
 */
function fakeDoc(initial?: Record<string, unknown>, beforeWrite: (doc: ReturnType<typeof fakeDoc>) => void = () => {}) {
  const fail = (code: number) => Promise.reject(Object.assign(new Error(`grpc ${code}`), { code }));
  const doc = {
    data: initial,
    version: 0,
    reads: 0,
    writes: 0,
    /** Écriture d'un tiers. */
    put(data: Record<string, unknown> | undefined) { doc.data = data; doc.version++; },
    ref: {
      get: async () => (doc.reads++, { exists: doc.data !== undefined, data: () => doc.data, updateTime: doc.version }),
      update: async (data: Record<string, unknown>, precondition: { lastUpdateTime: number }) => {
        beforeWrite(doc);
        if (doc.data === undefined) return fail(5);
        if (precondition.lastUpdateTime !== doc.version) return fail(9);
        doc.writes++;
        return doc.put(data);
      },
      create: async (data: Record<string, unknown>) => {
        beforeWrite(doc);
        if (doc.data !== undefined) return fail(6);
        doc.writes++;
        return doc.put(data);
      },
    } as any,
  };
  return doc;
}

/** Handler factice : compte ses appels. */
function handler<T>(result: T) {
  const calls: unknown[] = [];
  return { calls, run: async (request: unknown) => (calls.push(request), result) };
}

function fakeResponse() {
  const res = { code: 0, body: undefined as unknown, headers: {} as Record<string, string> };
  const response = {
    status(c: number) { res.code = c; return this; },
    set(k: string, v: string) { res.headers[k] = v; return this; },
    send(b: unknown) { res.body = b; return this; },
  };
  return { res, response: response as any };
}

/** Lignes écrites par le journal (stderr, comme dans owner_guard.test.ts) pendant `run`. */
async function logged(t: { mock: any }, run: () => Promise<unknown>): Promise<{ text: string; entries: any[] }> {
  const written: string[] = [];
  t.mock.method(process.stderr, "write", (chunk: unknown) => (written.push(String(chunk)), true));
  try {
    await run();
  } finally {
    t.mock.restoreAll();
  }
  const lines = written.filter((line) => line.includes("[débit]"));
  return { text: written.join(""), entries: lines.map((line) => JSON.parse(line)) };
}

test("decide : le premier appel ouvre la minute, alignée sur l'horloge", () => {
  assert.deepEqual(decide(undefined, T + 12_345, 10), { windowStart: T, count: 1 });
  assert.deepEqual(decide(undefined, T, 10), { windowStart: T, count: 1 });
  assert.deepEqual(decide(undefined, T + WINDOW_MS - 1, 10), { windowStart: T, count: 1 });
});

test("decide : jusqu'au plafond l'appel passe, au-delà il est refusé sans rien écrire", () => {
  let stored = undefined as ReturnType<typeof decide> | undefined;
  for (let n = 1; n <= 10; n++) {
    stored = decide(stored ?? undefined, T + n, 10);
    assert.deepEqual(stored, { windowStart: T, count: n });
  }
  assert.equal(decide(stored ?? undefined, T + 11, 10), null);
  assert.equal(decide({ windowStart: T, count: 99 }, T + 11, 10), null);
  assert.equal(decide(undefined, T, 0), null);
});

test("decide : remise à zéro dès la minute suivante, même après un plafond atteint", () => {
  assert.deepEqual(decide({ windowStart: T, count: 10 }, T + WINDOW_MS, 10), { windowStart: T + WINDOW_MS, count: 1 });
  assert.deepEqual(decide({ windowStart: T, count: 3 }, T + 5 * WINDOW_MS + 1, 10), { windowStart: T + 5 * WINDOW_MS, count: 1 });
});

test("decide : un compteur illisible repart de zéro", () => {
  for (const stored of [{}, { windowStart: T }, { count: 4 }, { windowStart: T, count: "4" }, { windowStart: String(T), count: 4 }]) {
    assert.deepEqual(decide(stored as any, T, 10), { windowStart: T, count: 1 }, JSON.stringify(stored));
  }
});

test("consumeAt : crée le compteur avec expireAt en fin de minute, compte jusqu'au plafond, puis refuse sans écrire", async () => {
  const doc = fakeDoc();
  for (let n = 1; n <= 3; n++) {
    assert.equal(await consumeAt(doc.ref, 3, () => T + n), true);
    assert.deepEqual(doc.data, { windowStart: T, count: n, expireAt: new Date(T + WINDOW_MS) });
  }
  assert.equal(await consumeAt(doc.ref, 3, () => T + 4), false);
  assert.equal(doc.writes, 3);
  // Minute suivante : le même document repart de 1.
  assert.equal(await consumeAt(doc.ref, 3, () => T + WINDOW_MS), true);
  assert.deepEqual(doc.data, { windowStart: T + WINDOW_MS, count: 1, expireAt: new Date(T + 2 * WINDOW_MS) });
});

test("consumeAt : un autre appel écrit entre la lecture et l'écriture = relecture, aucun appel n'est perdu", async () => {
  // Compteur existant, modifié par un tiers (précondition lastUpdateTime) : 4 + le tiers + cet appel = 6.
  let interferences = 1;
  const updated = fakeDoc({ windowStart: T, count: 4 }, (doc) => {
    if (interferences-- > 0) doc.put({ windowStart: T, count: 5 });
  });
  assert.equal(await consumeAt(updated.ref, 10, () => T), true);
  assert.equal((updated.data as any).count, 6);
  assert.equal(updated.reads, 2);
  // Compteur absent, créé par un tiers entre-temps (create refusé).
  interferences = 1;
  const created = fakeDoc(undefined, (doc) => {
    if (interferences-- > 0) doc.put({ windowStart: T, count: 1 });
  });
  assert.equal(await consumeAt(created.ref, 10, () => T), true);
  assert.equal((created.data as any).count, 2);
  // Compteur supprimé (TTL) entre la lecture et l'écriture : recréé.
  interferences = 1;
  const expired = fakeDoc({ windowStart: T - WINDOW_MS, count: 9 }, (doc) => {
    if (interferences-- > 0) doc.put(undefined);
  });
  assert.equal(await consumeAt(expired.ref, 10, () => T), true);
  assert.deepEqual(expired.data, { windowStart: T, count: 1, expireAt: new Date(T + WINDOW_MS) });
});

test("consumeAt : le tiers atteint le plafond pendant la course = refus à la relecture", async () => {
  let interferences = 1;
  const doc = fakeDoc({ windowStart: T, count: 9 }, (d) => {
    if (interferences-- > 0) d.put({ windowStart: T, count: 10 });
  });
  assert.equal(await consumeAt(doc.ref, 10, () => T), false);
  assert.equal((doc.data as any).count, 10);
});

test("consumeAt : course perdue à chaque tentative = refus après 5 lectures, sans boucle infinie ni écriture", async () => {
  const doc = fakeDoc({ windowStart: T, count: 0 }, (d) => d.put({ windowStart: T, count: 0 }));
  assert.equal(await consumeAt(doc.ref, 10, () => T), false);
  assert.equal(doc.reads, 5);
  assert.equal(doc.writes, 0);
});

test("consumeAt : une erreur qui n'est pas une course perdue remonte (panne du compteur)", async () => {
  const unavailable = Object.assign(new Error("14 UNAVAILABLE"), { code: 14 });
  await assert.rejects(consumeAt({ get: async () => Promise.reject(unavailable) } as any, 10), unavailable);
  const doc = fakeDoc(undefined, () => {
    throw unavailable;
  });
  await assert.rejects(consumeAt(doc.ref, 10), unavailable);
});

test("clientIp : la DERNIÈRE entrée non vide de X-Forwarded-For, jamais la première (forgeable par l'appelant)", () => {
  assert.equal(clientIp(raw(IP)), IP);
  assert.equal(clientIp(raw(`1.2.3.4, ${IP}`)), IP);
  assert.equal(clientIp(raw(`1.2.3.4,5.6.7.8 ,  ${IP}  `)), IP);
  assert.equal(clientIp(raw(`1.2.3.4, ${IP}, , `)), IP);
  assert.equal(clientIp(raw("1.2.3.4, 2001:db8::1")), "2001:db8:0:0::/64");
  // Même adresse réelle, première entrée différente à chaque requête : même clé.
  assert.equal(clientIp(raw(`9.9.9.9, ${IP}`)), clientIp(raw(`8.8.8.8, ${IP}`)));
});

test("clientIp : sans en-tête exploitable, l'adresse de la connexion ; sinon chaîne vide", () => {
  assert.equal(clientIp(raw(undefined, "10.0.0.1")), "10.0.0.1");
  assert.equal(clientIp(raw(" , ", "10.0.0.1")), "10.0.0.1");
  assert.equal(clientIp(raw(undefined, undefined)), "");
  assert.equal(clientIp({ get: () => undefined } as any), "");
});

test("clientIp : une adresse IPv6 se réduit à son préfixe /64, quelle que soit son écriture", () => {
  // Un abonné dispose du /64 entier : toutes ses adresses donnent la même clé.
  for (const address of ["2001:db8:1:2::1", "2001:db8:1:2:ffff:ffff:ffff:ffff", "2001:0DB8:0001:0002:0000:0000:0000:0009", "2001:db8:1:2::9%eth0"]) {
    assert.equal(clientIp(raw(address)), "2001:db8:1:2::/64", address);
  }
  assert.notEqual(clientIp(raw("2001:db8:1:3::1")), clientIp(raw("2001:db8:1:2::1")));
  // `::` tient la place d'un nombre variable de groupes nuls, devant, au milieu ou à la fin.
  assert.equal(clientIp(raw("1::2:3:4:5:6:7")), "1:0:2:3::/64");
  assert.equal(clientIp(raw("1:2:3:4:5:6:7::")), "1:2:3:4::/64");
  assert.equal(clientIp(raw("::1")), "0:0:0:0::/64");
  assert.equal(clientIp(raw("::")), "0:0:0:0::/64");
  // Identifiant de zone retiré avant toute lecture : `isIP` de Node refuse celui-ci tel quel.
  assert.equal(clientIp(raw("fe80::1%eth_0")), "fe80:0:0:0::/64");
  // Une fin en notation IPv4 compte pour deux groupes.
  assert.equal(clientIp(raw("64:ff9b::203.0.113.7")), "64:ff9b:0:0::/64");
  assert.equal(clientIp(raw("1::2:3:4:5:203.0.113.7")), "1:0:2:3::/64");
  assert.equal(clientIp(raw(undefined, "2001:db8:1:2::1")), "2001:db8:1:2::/64");
});

test("clientIp : IPv4 inchangée, `::ffff:a.b.c.d` vaut l'IPv4, ce qui n'est pas une adresse sort tel quel", () => {
  assert.equal(clientIp(raw(`::ffff:${IP}`)), IP);
  assert.equal(clientIp(raw(undefined, `::FFFF:${IP}`)), IP);
  assert.equal(hashIp(clientIp(raw(`::ffff:${IP}`))), hashIp(clientIp(raw(IP))));
  assert.equal(clientIp(raw("203.0.113.255")), "203.0.113.255");
  assert.equal(clientIp(raw("unknown")), "unknown");
  assert.equal(clientIp(raw("2001:db8:::1")), "2001:db8:::1");
});

test("hashIp : 32 hexadécimaux stables, sans l'adresse, distincts d'une adresse à l'autre", () => {
  assert.match(hashIp(IP), /^[0-9a-f]{32}$/);
  assert.equal(hashIp(IP), hashIp(IP));
  assert.notEqual(hashIp(IP), hashIp("203.0.113.8"));
  assert.ok(!hashIp(IP).includes(IP));
});

test("appelable, appelant connecté : compteur par uid, plafond uid, le handler reçoit la requête", async () => {
  const { asked, consume } = counter();
  const { calls, run } = handler({ ok: true });
  const request = { data: { x: 1 }, auth: auth("jean"), rawRequest: raw(IP) } as any;
  assert.deepEqual(await callableLimiter(consume)("leaveEvent", run)(request), { ok: true });
  assert.deepEqual(asked, [["leaveEvent_uid_jean", DEFAULT_LIMITS.uid]]);
  assert.deepEqual(calls, [request]);
});

test("appelable, appelant non connecté : compteur par adresse hachée, plafond ip, l'adresse n'apparaît pas dans la clé", async () => {
  const { asked, consume } = counter();
  const { calls, run } = handler(true);
  const call = callableLimiter(consume)("emailIsAlreadyUsed", run, { uid: 10, ip: 30 });
  assert.equal(await call({ data: { email: "a@b.fr" }, auth: undefined, rawRequest: raw(`1.2.3.4, ${IP}`) } as any), true);
  assert.deepEqual(asked, [[`emailIsAlreadyUsed_ip_${hashIp(IP)}`, 30]]);
  assert.ok(!asked[0][0].includes(IP));
  assert.equal(calls.length, 1);
});

test("plafond sans uid (fonction ouverte sans connexion) : un appelant connecté reste compté par son adresse IP", async () => {
  const { asked, consume } = counter();
  const call = callableLimiter(consume)("emailIsAlreadyUsed", handler(true).run, { ip: 30 });
  // Deux comptes jetables et un appel sans connexion, même adresse : un seul compteur.
  for (const caller of [auth("jetable-1"), auth("jetable-2"), undefined]) {
    await call({ data: { email: "a@b.fr" }, auth: caller, rawRequest: raw(IP) } as any);
  }
  assert.deepEqual(asked, Array(3).fill([`emailIsAlreadyUsed_ip_${hashIp(IP)}`, 30]));
});

test("appelable : un compteur par fonction (le même appelant ne partage pas son plafond entre deux fonctions)", async () => {
  const { asked, consume } = counter();
  const limit = callableLimiter(consume);
  const request = { data: null, auth: auth("jean"), rawRequest: raw(IP) } as any;
  await limit("recordStat", handler(1).run, { uid: 30, ip: 60 })(request);
  await limit("declineFriendRequest", handler(1).run, { uid: 30, ip: 10 })(request);
  assert.deepEqual(asked, [["recordStat_uid_jean", 30], ["declineFriendRequest_uid_jean", 30]]);
});

test("appelable au-delà du plafond : HttpsError resource-exhausted LEVÉE (ni false ni { error }), handler jamais appelé", async () => {
  const { calls, run } = handler(true);
  const call = callableLimiter(counter(false).consume)("emailIsAlreadyUsed", run);
  for (const request of [{ data: {}, auth: undefined, rawRequest: raw(IP) }, { data: {}, auth: auth("jean"), rawRequest: raw(IP) }]) {
    await assert.rejects(call(request as any), (e: any) => e?.code === "resource-exhausted" && /Trop de demandes/.test(e.message));
  }
  assert.equal(calls.length, 0);
});

test("refus journalisé : fonction et type de clé, sans adresse IP, sans uid, sans charge utile", async (t) => {
  const call = callableLimiter(counter(false).consume)("sendResetPassword", handler(true).run);
  const { text, entries } = await logged(t, async () => {
    await assert.rejects(call({ data: { email: "victime@mail.fr" }, auth: undefined, rawRequest: raw(IP) } as any));
    await assert.rejects(call({ data: { email: "victime@mail.fr" }, auth: auth("jean"), rawRequest: raw(IP) } as any));
  });
  assert.deepEqual(entries, [
    { cle: "ip", severity: "WARNING", message: "[débit] sendResetPassword refusé : plafond de 10 par minute atteint" },
    { cle: "uid", severity: "WARNING", message: "[débit] sendResetPassword refusé : plafond de 10 par minute atteint" },
  ]);
  for (const secret of [IP, hashIp(IP), "jean", "victime"]) assert.ok(!text.includes(secret), secret);
});

test("panne du compteur : l'appel passe et l'erreur est journalisée", async (t) => {
  const { calls, run } = handler("ok");
  const down = counter(() => {
    throw Object.assign(new Error("14 UNAVAILABLE: firestore injoignable"), { code: 14 });
  });
  const { entries } = await logged(t, async () => {
    assert.equal(await callableLimiter(down.consume)("leaveEvent", run)({ data: {}, auth: auth("jean"), rawRequest: raw(IP) } as any), "ok");
  });
  assert.equal(calls.length, 1);
  assert.equal(entries.length, 1);
  assert.equal(entries[0].severity, "ERROR");
  assert.match(entries[0].message, /\[débit\] leaveEvent : compteur indisponible, appel laissé passer/);
});

test("compteur muet (Firestore injoignable tarde à rendre son erreur) : l'appel passe après le délai, journalisé", async (t) => {
  const { calls, run } = handler("ok");
  const never: Consume = () => new Promise<boolean>(() => {});
  const started = Date.now();
  const { entries } = await logged(t, async () => {
    assert.equal(await limiter(never, 30).callable("leaveEvent", run)({ data: {}, auth: auth("jean"), rawRequest: raw(IP) } as any), "ok");
  });
  assert.ok(Date.now() - started >= 25);
  assert.equal(calls.length, 1);
  assert.equal(entries.length, 1);
  assert.match(entries[0].message, /compteur indisponible, appel laissé passer[\s\S]*compteur sans réponse après 30 ms/);
});

test("erreur synchrone du compteur (identifiant de document invalide) : même traitement qu'une panne", async (t) => {
  const { calls, run } = handler("ok");
  const broken: Consume = () => {
    throw new Error("chemin invalide");
  };
  const { entries } = await logged(t, async () => {
    assert.equal(await callableLimiter(broken)("leaveEvent", run)({ data: {}, auth: auth("a/b"), rawRequest: raw(IP) } as any), "ok");
  });
  assert.equal(calls.length, 1);
  assert.equal(entries.length, 1);
});

test("HTTP : compteur par adresse hachée ; sous le plafond le handler est appelé", async () => {
  const { asked, consume } = counter();
  const { calls, run } = handler(undefined);
  const { res, response } = fakeResponse();
  const request = raw(`1.2.3.4, ${IP}`);
  await requestLimiter(consume)("onSendLandingPageMail", run as any)(request, response);
  assert.deepEqual(asked, [[`onSendLandingPageMail_ip_${hashIp(IP)}`, DEFAULT_LIMITS.ip]]);
  assert.deepEqual(calls, [request]);
  assert.equal(res.code, 0); // la réponse appartient au handler
});

test("HTTP au-delà du plafond : 429 avec Retry-After AVANT le handler, qui n'est pas appelé", async () => {
  const { calls, run } = handler(undefined);
  const { res, response } = fakeResponse();
  await requestLimiter(counter(false).consume)("deleteAccountByEmail", run as any)(raw(IP), response);
  assert.equal(res.code, 429);
  assert.equal(res.headers["Retry-After"], "60");
  assert.deepEqual(res.body, { error: "too many requests" });
  assert.equal(calls.length, 0);
});

test("HTTP, panne du compteur : le handler est appelé", async (t) => {
  const { calls, run } = handler(undefined);
  const { res, response } = fakeResponse();
  const down = counter(() => {
    throw new Error("firestore injoignable");
  });
  const { entries } = await logged(t, async () => {
    await requestLimiter(down.consume)("onSendLandingPageMail", run as any)(raw(IP), response);
  });
  assert.equal(calls.length, 1);
  assert.equal(res.code, 0);
  assert.equal(entries.length, 1);
});

/** `n` appels simultanés de la même adresse, sans connexion : nombre d'appels passés (handler exécuté) et refusés. */
async function burst(call: (request: any) => Promise<unknown>, n: number) {
  const results = await Promise.all(Array.from({ length: n }, () => call({ data: {}, auth: undefined, rawRequest: raw(IP) }).then(() => "passe", (e: any) => e?.code)));
  return { passed: results.filter((r) => r === "passe").length, refused: results.filter((r) => r === "resource-exhausted").length };
}

test("comptage en mémoire : au plafond, refus sans consulter le compteur ; les autres clés ne sont pas touchées", async () => {
  const { asked, consume } = counter();
  const { calls, run } = handler(true);
  const limit = callableLimiter(consume);
  const call = limit("sendResetPassword", run, { ip: 3 });
  const request = { data: {}, auth: undefined, rawRequest: raw(IP) } as any;
  for (let n = 0; n < 3; n++) assert.equal(await call(request), true);
  for (let n = 0; n < 4; n++) await assert.rejects(call(request), (e: any) => e?.code === "resource-exhausted");
  assert.equal(asked.length, 3);
  assert.equal(calls.length, 3);
  // Autre adresse, autre fonction : chacune a son compte.
  assert.equal(await call({ data: {}, auth: undefined, rawRequest: raw("203.0.113.8") } as any), true);
  assert.equal(await limit("emailIsAlreadyUsed", run, { ip: 3 })(request), true);
  assert.equal(asked.length, 5);
});

test("compteur en panne + rafale : au plus « plafond » appels passent, les suivants sont refusés", async (t) => {
  const { calls, run } = handler("ok");
  const down = counter(() => {
    throw Object.assign(new Error("14 UNAVAILABLE: firestore injoignable"), { code: 14 });
  });
  const call = callableLimiter(down.consume)("sendResetPassword", run, { ip: 10 });
  const { entries } = await logged(t, async () => {
    assert.deepEqual(await burst(call, 500), { passed: 10, refused: 490 });
    // Toujours en panne, même minute : plus rien ne passe.
    assert.deepEqual(await burst(call, 50), { passed: 0, refused: 50 });
  });
  assert.equal(calls.length, 10);
  assert.equal(down.asked.length, 10);
  assert.equal(entries.filter((entry) => entry.severity === "ERROR").length, 10);
  assert.equal(entries.filter((entry) => entry.severity === "WARNING").length, 540);
});

test("compteur lent + rafale : seuls « plafond » appels attendent le compteur et passent au délai, la rafale ne le charge pas", async (t) => {
  const { calls, run } = handler("ok");
  let asked = 0;
  const never: Consume = () => (asked++, new Promise<boolean>(() => {}));
  const call = limiter(never, 30).callable("sendResetPassword", run, { ip: 10 });
  await logged(t, async () => {
    assert.deepEqual(await burst(call, 500), { passed: 10, refused: 490 });
  });
  assert.equal(asked, 10);
  assert.equal(calls.length, 10);
});

test("HTTP, compteur en panne + rafale : au plus le plafond par défaut passe", async (t) => {
  const { calls, run } = handler(undefined);
  const down = counter(() => {
    throw new Error("firestore injoignable");
  });
  const endpoint = requestLimiter(down.consume)("deleteAccountByEmail", run as any);
  const codes: number[] = [];
  await logged(t, async () => {
    await Promise.all(Array.from({ length: 100 }, async () => {
      const { res, response } = fakeResponse();
      await endpoint(raw(IP), response);
      codes.push(res.code);
    }));
  });
  assert.equal(calls.length, DEFAULT_LIMITS.ip);
  assert.equal(codes.filter((code) => code === 429).length, 100 - DEFAULT_LIMITS.ip);
});

test("comptage en mémoire : remis à zéro à la minute suivante", async (t) => {
  let clock = T + 59_000;
  const down = counter(() => {
    throw new Error("firestore injoignable");
  });
  const call = limiter(down.consume, 30, () => clock).callable("sendResetPassword", handler("ok").run, { ip: 10 });
  await logged(t, async () => {
    assert.deepEqual(await burst(call, 25), { passed: 10, refused: 15 });
    clock = T + WINDOW_MS - 1;
    assert.deepEqual(await burst(call, 25), { passed: 0, refused: 25 });
    clock = T + WINDOW_MS;
    assert.deepEqual(await burst(call, 25), { passed: 10, refused: 15 });
  });
});

test("comptage en mémoire : table bornée — pleine, elle est vidée et le compteur est de nouveau consulté", async () => {
  const { asked, consume } = counter();
  const call = callableLimiter(consume)("leaveEvent", handler(true).run, { uid: 1, ip: 1 });
  const as = (uid: string) => call({ data: {}, auth: auth(uid), rawRequest: raw(IP) } as any);
  await as("jean");
  await assert.rejects(as("jean"));
  // Un appelant qui change de clé à chaque requête : MAX_LOCAL_KEYS - 1 autres clés remplissent la table, la suivante la vide.
  for (let n = 1; n < MAX_LOCAL_KEYS; n++) await as(`autre-${n}`);
  await assert.rejects(as("jean"));
  await as("celle-de-trop");
  assert.equal(asked.length, MAX_LOCAL_KEYS + 1);
  await as("jean");
  assert.equal(asked[asked.length - 1][0], "leaveEvent_uid_jean");
});
