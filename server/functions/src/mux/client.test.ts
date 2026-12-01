import { test } from "node:test";
import * as assert from "node:assert/strict";
import { createAsset, MuxRequestError } from "./client";
import { assetRequest } from "./mux";

const ID = "token-id-123";
const SECRET = "token-secret-456";
const URL_IN = "https://firebasestorage.googleapis.com/v0/b/b/o/posts%2Fu1%2Fp1.mp4?alt=media&token=storage-token-789";

interface Call {
  url: string;
  init: RequestInit;
}

/** `fetch` factice : enregistre l'appel, répond ce qu'on lui dit (ou échoue). */
function fakeFetch(reply: { status?: number; body?: unknown; throws?: unknown }) {
  const calls: Call[] = [];
  const fetchFn = (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    if (reply.throws !== undefined) throw reply.throws;
    return new Response(typeof reply.body === "string" ? reply.body : JSON.stringify(reply.body ?? {}), { status: reply.status ?? 201 });
  }) as unknown as typeof fetch;
  return { fetchFn, calls };
}

const create = (reply: Parameters<typeof fakeFetch>[0], over: Partial<Parameters<typeof createAsset>[0]> = {}) => {
  const f = fakeFetch(reply);
  return { ...f, result: createAsset({ fetchFn: f.fetchFn, tokenId: ID, tokenSecret: SECRET, url: URL_IN, postId: "p1", ...over }) };
};

test("appel : POST sur /video/v1/assets, Basic id:secret, JSON, corps = assetRequest ; renvoie l'id de l'asset", async () => {
  const { calls, result } = create({ status: 201, body: { data: { id: "asset-1", status: "preparing", playback_ids: [{ id: "PB", policy: "public" }] } } });
  assert.equal(await result, "asset-1");
  assert.equal(calls.length, 1);
  assert.equal(calls[0].url, "https://api.mux.com/video/v1/assets");
  assert.equal(calls[0].init.method, "POST");
  const headers = calls[0].init.headers as Record<string, string>;
  assert.equal(headers.Authorization, `Basic ${Buffer.from(`${ID}:${SECRET}`).toString("base64")}`);
  assert.equal(headers["Content-Type"], "application/json");
  assert.deepEqual(JSON.parse(String(calls[0].init.body)), assetRequest(URL_IN, "p1"));
  assert.ok(calls[0].init.signal instanceof AbortSignal, "délai borné");
});

test("erreur 4xx (clé refusée, entrée invalide) : définitive, le message de Mux est repris, sans secret ni URL", async () => {
  for (const status of [400, 401, 403, 404, 422]) {
    const { result } = create({ status, body: { error: { type: "invalid_parameters", messages: [`Input URL is not reachable: ${URL_IN}`] } } });
    await assert.rejects(result, (e: unknown) => {
      assert.ok(e instanceof MuxRequestError);
      assert.equal(e.retryable, false, String(status));
      assert.match(e.message, new RegExp(String(status)));
      assert.match(e.message, /Input URL is not reachable/);
      assert.match(e.message, /<url>/);
      for (const leak of [ID, SECRET, "storage-token-789", "Basic "]) assert.ok(!e.message.includes(leak), `fuite : ${leak}`);
      return true;
    });
  }
});

test("429, 5xx, réseau coupé ou délai dépassé : passagers, la plateforme peut rejouer", async () => {
  for (const reply of [{ status: 429 }, { status: 500 }, { status: 502 }, { status: 503 }, { throws: new TypeError("fetch failed") }, { throws: Object.assign(new Error("The operation was aborted due to timeout"), { name: "TimeoutError" }) }]) {
    const { result } = create(reply);
    await assert.rejects(result, (e: unknown) => e instanceof MuxRequestError && e.retryable === true);
  }
});

test("une réponse 2xx sans identifiant d'asset ou illisible : définitive (rien à rejouer sans risque de doublon)", async () => {
  for (const body of [{ data: {} }, { data: { id: "" } }, {}, "pas du json", { data: { id: 42 } }]) {
    const { result } = create({ status: 201, body });
    await assert.rejects(result, (e: unknown) => e instanceof MuxRequestError && e.retryable === false);
  }
});

test("jetons absents : définitif, aucun appel réseau", async () => {
  for (const over of [{ tokenId: undefined }, { tokenSecret: undefined }, { tokenId: "  " }, { tokenSecret: "" }]) {
    const { calls, result } = create({ status: 201, body: { data: { id: "x" } } }, over);
    await assert.rejects(result, (e: unknown) => e instanceof MuxRequestError && e.retryable === false && !e.message.includes(SECRET));
    assert.equal(calls.length, 0);
  }
});
