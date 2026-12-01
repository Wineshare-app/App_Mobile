import { test } from "node:test";
import * as assert from "node:assert/strict";
import { ingestHandler } from "./ingest";
import { MuxRequestError } from "./client";
import { markReady, type Edit } from "./mux";

const BUCKET = "wineshare-448aa.firebasestorage.app";
const VIDEO_URL = `https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/${encodeURIComponent("posts/u1/p1.mp4")}?alt=media&token=tok`;
const post = (over: Record<string, unknown> = {}) => ({ authorId: "u1", status: "published", media: [{ type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg" }], ...over });
const snap = (data: unknown) => ({ data: () => data }) as never;
const ctx = (postId = "p1") => ({ params: { postId } });

/** Les posts en mémoire : `edit` rejoue les VRAIES transitions, comme la transaction Firestore (atomique : rien ne s'intercale). */
function memory(initial: Record<string, unknown[]> = { p1: post().media }) {
  const posts = new Map(Object.entries(initial));
  const edit = async (postId: string, fn: (media: unknown) => Edit): Promise<string | null> => {
    if (!posts.has(postId)) return "post-missing";
    const result = fn(posts.get(postId));
    if ("skip" in result) return result.skip;
    posts.set(postId, result.write);
    return null;
  };
  const video = (postId = "p1") => (posts.get(postId) ?? [])[0] as Record<string, unknown>;
  return { posts, edit, video };
}

const handlerWith = (store: ReturnType<typeof memory>, createAsset: (url: string, postId: string) => Promise<string>) => ingestHandler({ bucket: () => BUCKET, edit: store.edit, createAsset });

test("création : la vidéo est réclamée, envoyée à Mux avec son URL Storage et le post en garde l'asset (processing)", async () => {
  const store = memory();
  const calls: [string, string][] = [];
  await handlerWith(store, async (url, id) => (calls.push([url, id]), "asset-1"))(snap(post()), ctx());
  assert.deepEqual(calls, [[VIDEO_URL, "p1"]]);
  assert.deepEqual(store.video(), { type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg", muxStatus: "processing", muxAssetId: "asset-1" });
});

test("création : seed, photo, URL étrangère, brouillon : Mux n'est pas appelé et le post n'est pas touché", async () => {
  const cases = [post({ seed: true }), post({ media: [{ type: "photo", url: "https://x/y.jpg" }] }), post({ media: [{ type: "video", url: "https://test-videos.co.uk/bbb.mp4" }] }), post({ status: "draft" })];
  for (const data of cases) {
    const store = memory({ p1: data.media as unknown[] });
    const before = JSON.stringify([...store.posts]);
    let calls = 0;
    await handlerWith(store, async () => (calls++, "x"))(snap(data), ctx());
    assert.equal(calls, 0);
    assert.equal(JSON.stringify([...store.posts]), before);
  }
});

test("rejeu de l'évènement (livraison double, y compris simultanée) : un seul asset", async () => {
  const store = memory();
  let calls = 0;
  const handler = handlerWith(store, async () => {
    calls++;
    await new Promise((r) => setTimeout(r, 5));
    return "asset-1";
  });
  await Promise.all([handler(snap(post()), ctx()), handler(snap(post()), ctx())]);
  await handler(snap(post()), ctx());
  assert.equal(calls, 1);
  assert.equal(store.video().muxAssetId, "asset-1");
});

test("erreur passagère de Mux : la réclamation est levée, l'erreur est relancée (la plateforme rejoue), le rejeu aboutit", async () => {
  const store = memory();
  await assert.rejects(handlerWith(store, async () => { throw new MuxRequestError("Mux : HTTP 503", true); })(snap(post()), ctx()), /HTTP 503/);
  assert.equal(store.video().muxStatus, undefined, "réclamation levée");
  await handlerWith(store, async () => "asset-2")(snap(post()), ctx());
  assert.equal(store.video().muxAssetId, "asset-2");
});

test("erreur inattendue (pas de Mux) : même traitement qu'une erreur passagère", async () => {
  const store = memory();
  await assert.rejects(handlerWith(store, async () => { throw new Error("boum"); })(snap(post()), ctx()), /boum/);
  assert.equal(store.video().muxStatus, undefined);
});

test("erreur définitive de Mux (clé refusée, entrée invalide) : pas de relance, error, jamais retentée", async () => {
  const store = memory();
  let calls = 0;
  const handler = handlerWith(store, async () => { calls++; throw new MuxRequestError("Mux : HTTP 401", false); });
  await handler(snap(post()), ctx());
  assert.equal(store.video().muxStatus, "error");
  await handler(snap(post()), ctx());
  assert.equal(calls, 1);
});

test("le webhook arrive avant l'écriture de l'id : l'état prêt n'est pas écrasé par processing", async () => {
  const store = memory();
  await handlerWith(store, async () => {
    await store.edit("p1", (m) => markReady(m, "asset-1", "PlayBack123")); // évènement video.asset.ready livré pendant la réponse de Mux
    return "asset-1";
  })(snap(post()), ctx());
  assert.deepEqual(store.video(), { type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg", muxStatus: "ready", muxAssetId: "asset-1", playbackId: "PlayBack123", hlsUrl: "https://stream.mux.com/PlayBack123.m3u8" });
});

test("bucket par défaut introuvable : Mux n'est pas appelé, aucune relance (le déclencheur reçoit tous les posts)", async () => {
  const store = memory();
  let calls = 0;
  const handler = ingestHandler({ bucket: () => { throw new Error("Bucket name not specified or invalid"); }, edit: store.edit, createAsset: async () => (calls++, "x") });
  await handler(snap(post()), ctx());
  assert.equal(calls, 0);
  assert.equal(store.video().muxStatus, undefined);
});

test("post disparu entre l'évènement et la réclamation : Mux n'est pas appelé", async () => {
  const store = memory({});
  let calls = 0;
  await handlerWith(store, async () => (calls++, "x"))(snap(post()), ctx());
  assert.equal(calls, 0);
});

test("la réclamation d'un post déjà pris en charge est respectée (état courant, pas l'évènement)", async () => {
  const store = memory({ p1: [{ type: "video", url: VIDEO_URL, muxStatus: "processing", muxAssetId: "a0" }] });
  let calls = 0;
  await handlerWith(store, async () => (calls++, "x"))(snap(post()), ctx()); // l'évènement de création ne portait pas encore de muxStatus
  assert.equal(calls, 0);
  assert.equal(store.video().muxAssetId, "a0");
});
