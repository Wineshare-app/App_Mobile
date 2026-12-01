import { test } from "node:test";
import * as assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { webhookHandler } from "./webhook";
import { SIGNATURE_TOLERANCE_MS, type Edit } from "./mux";

const SECRET = "whsec_test";
const NOW = 1_700_000_000_000;
const VIDEO_URL = "https://firebasestorage.googleapis.com/v0/b/b/o/posts%2Fu1%2Fp1.mp4?alt=media&token=tok";
const sign = (body: string, t = NOW / 1000, secret = SECRET) => `t=${t},v1=${createHmac("sha256", secret).update(`${t}.${body}`).digest("hex")}`;

const ready = (data: Record<string, unknown> = {}) => ({ type: "video.asset.ready", id: "evt-1", data: { id: "asset-1", passthrough: "p1", status: "ready", playback_ids: [{ id: "PlayBack123", policy: "public" }], ...data } });
const errored = (data: Record<string, unknown> = {}) => ({ type: "video.asset.errored", id: "evt-2", data: { id: "asset-1", passthrough: "p1", errors: { type: "invalid_input", messages: ["Failed to download"] }, ...data } });
const processing = () => [{ type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg", muxStatus: "processing", muxAssetId: "asset-1" }];

interface Opts {
  method?: string;
  event?: unknown;
  raw?: string;
  header?: string;
  secret?: string;
  posts?: Record<string, unknown[]>;
  editFails?: boolean;
  now?: number;
}

/** Appelle le handler avec une requête signée et un magasin de posts en mémoire qui rejoue les vraies transitions. */
async function call(opts: Opts = {}) {
  const raw = opts.raw ?? JSON.stringify("event" in opts ? opts.event : ready());
  const header = "header" in opts ? opts.header : sign(raw);
  const posts = new Map(Object.entries(opts.posts ?? { p1: processing() }));
  const edits: string[] = [];
  const writes: string[] = [];
  const res = { code: 0, body: undefined as unknown, headers: {} as Record<string, string> };
  const response = {
    status(c: number) { res.code = c; return this; },
    set(k: string, v: string) { res.headers[k] = v; return this; },
    send(b: unknown) { res.body = b; return this; },
  };
  const request = { method: opts.method ?? "POST", rawBody: Buffer.from(raw), get: (name: string) => (name.toLowerCase() === "mux-signature" ? header : undefined) };
  const handler = webhookHandler({
    secret: () => ("secret" in opts ? opts.secret : SECRET),
    edit: async (postId, fn: (media: unknown) => Edit) => {
      edits.push(postId);
      if (opts.editFails) throw new Error("transaction impossible");
      if (!posts.has(postId)) return "post-missing";
      const result = fn(posts.get(postId));
      if ("skip" in result) return result.skip;
      writes.push(postId);
      posts.set(postId, result.write);
      return null;
    },
    now: () => opts.now ?? NOW,
  });
  await handler(request as never, response as never);
  return { res, posts, edits, writes, video: () => (posts.get("p1") ?? [])[0] as Record<string, unknown> };
}

test("hors POST : 405 avec l'en-tête Allow, rien d'écrit", async () => {
  for (const method of ["GET", "PUT", "DELETE", "OPTIONS"]) {
    const { res, edits } = await call({ method });
    assert.equal(res.code, 405, method);
    assert.equal(res.headers.Allow, "POST");
    assert.equal(edits.length, 0);
  }
});

test("signature fausse, absente, périmée ou secret non configuré : 401, rien d'écrit", async () => {
  const raw = JSON.stringify(ready());
  const cases: Opts[] = [
    { header: sign(raw, NOW / 1000, "autre") },
    { header: "" },
    { header: undefined },
    { header: sign(raw, (NOW - SIGNATURE_TOLERANCE_MS - 1000) / 1000) },
    { header: sign('{"autre":1}') },
    { secret: undefined },
    { secret: "" },
  ];
  for (const c of cases) {
    const { res, edits } = await call(c);
    assert.equal(res.code, 401, JSON.stringify(c));
    assert.equal(edits.length, 0);
  }
});

test("la signature est examinée avant le contenu : un corps illisible mal signé est un 401, pas un 400", async () => {
  assert.equal((await call({ raw: "pas du json", header: "t=1,v1=00" })).res.code, 401);
});

test("signé mais corps illisible ou sans type : 400, rien d'écrit", async () => {
  for (const raw of ["pas du json", "[]", "{}", "null", '{"type":3}']) {
    const { res, edits } = await call({ raw, header: sign(raw) });
    assert.equal(res.code, 400, raw);
    assert.equal(edits.length, 0);
  }
});

test("video.asset.ready : 200, le post reçoit playbackId et hlsUrl, URL directe et vignette conservées", async () => {
  const { res, video } = await call();
  assert.equal(res.code, 200);
  assert.deepEqual(video(), { type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg", muxStatus: "ready", muxAssetId: "asset-1", playbackId: "PlayBack123", hlsUrl: "https://stream.mux.com/PlayBack123.m3u8" });
});

test("video.asset.ready rejoué (Mux réessaie, livraison double) : 200 et aucune seconde écriture", async () => {
  const first = await call();
  const again = await call({ posts: Object.fromEntries(first.posts) });
  assert.equal(again.res.code, 200);
  assert.equal(again.writes.length, 0);
  assert.deepEqual(again.video(), first.video());
});

test("asset en double (autre id) sur un post déjà prêt : 200, ignoré", async () => {
  const first = await call();
  const again = await call({ event: ready({ id: "asset-2", playback_ids: [{ id: "Other12345", policy: "public" }] }), posts: Object.fromEntries(first.posts) });
  assert.equal(again.res.code, 200);
  assert.equal(again.writes.length, 0);
  assert.equal(again.video().playbackId, "PlayBack123");
});

test("video.asset.errored : 200, error, la lecture directe continue (URL conservée, aucun hlsUrl)", async () => {
  const { res, video } = await call({ event: errored() });
  assert.equal(res.code, 200);
  assert.equal(video().muxStatus, "error");
  assert.equal(video().url, VIDEO_URL);
  assert.equal(video().hlsUrl, undefined);
});

test("un asset en échec n'écrase jamais un asset prêt", async () => {
  const done = await call();
  const after = await call({ event: errored(), posts: Object.fromEntries(done.posts) });
  assert.equal(after.res.code, 200);
  assert.equal(after.video().muxStatus, "ready");
});

test("autres évènements (created, deleted, upload…) : 200, le post n'est même pas lu", async () => {
  for (const type of ["video.asset.created", "video.asset.updated", "video.asset.deleted", "video.upload.asset_created", "video.asset.static_renditions.ready"]) {
    const { res, edits } = await call({ event: { type, id: "e", data: { id: "asset-1", passthrough: "p1" } } });
    assert.equal(res.code, 200, type);
    assert.equal(edits.length, 0, type);
  }
});

test("asset sans passthrough exploitable (créé à la main dans le tableau de bord) ou sans identifiant de lecture : 200 sans écriture", async () => {
  for (const event of [ready({ passthrough: undefined }), ready({ passthrough: "a/b" }), ready({ playback_ids: [] }), ready({ id: undefined }), errored({ passthrough: undefined })]) {
    const { res, edits } = await call({ event });
    assert.equal(res.code, 200);
    assert.equal(edits.length, 0);
  }
});

test("post disparu : 200 (rien à retenter, Mux réessaierait 24 h pour rien)", async () => {
  const { res, writes } = await call({ posts: {} });
  assert.equal(res.code, 200);
  assert.equal(writes.length, 0);
});

test("écriture impossible : 500, Mux réessaiera", async () => {
  const { res } = await call({ editFails: true });
  assert.equal(res.code, 500);
  assert.equal((await call({ editFails: true, event: errored() })).res.code, 500);
});
