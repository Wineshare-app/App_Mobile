import { test } from "node:test";
import * as assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { assetRequest, claimVideo, failClaim, hlsUrlOf, ingestPlan, isPlaybackId, markErrored, markReady, parseEvent, recordAsset, releaseClaim, SIGNATURE_TOLERANCE_MS, verifySignature } from "./mux";

const BUCKET = "wineshare-448aa.firebasestorage.app";
const storageUrl = (path: string, bucket = BUCKET) => `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(path)}?alt=media&token=tok-1`;
const VIDEO_URL = storageUrl("posts/u1/p1.mp4");
const post = (over: Record<string, unknown> = {}) => ({ authorId: "u1", status: "published", media: [{ type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg" }], ...over });

// ── plan d'ingestion ──────────────────────────────────────────────────────────────────────────

test("plan : une vidéo publiée du bucket, de son auteur et de son post est ingérée avec son URL de téléchargement", () => {
  assert.deepEqual(ingestPlan(post(), "p1", BUCKET), { url: VIDEO_URL });
});

test("plan : seed, brouillon, photo, sans média ou déjà pris en charge : rien", () => {
  assert.deepEqual(ingestPlan(post({ seed: true }), "p1", BUCKET), { skip: "seed" });
  assert.deepEqual(ingestPlan(post({ status: "draft" }), "p1", BUCKET), { skip: "not-published" });
  assert.deepEqual(ingestPlan(post({ media: [{ type: "photo", url: "https://x/y.jpg" }] }), "p1", BUCKET), { skip: "no-video" });
  assert.deepEqual(ingestPlan(post({ media: [] }), "p1", BUCKET), { skip: "no-video" });
  assert.deepEqual(ingestPlan(post({ media: "nope" }), "p1", BUCKET), { skip: "no-video" });
  assert.deepEqual(ingestPlan(post({ media: [{ type: "video", url: VIDEO_URL, muxStatus: "ready" }] }), "p1", BUCKET), { skip: "already-handled" });
  assert.deepEqual(ingestPlan(undefined, "p1", BUCKET), { skip: "no-video" });
});

test("plan : seule une URL du bucket pour posts/{auteur}/{post}.mp4 est acceptée (jamais une URL choisie par le client)", () => {
  const refused = [
    "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4",
    storageUrl("posts/u1/p1.mp4", "autre-projet.firebasestorage.app"),
    storageUrl("posts/u2/p1.mp4"), // fichier d'un autre auteur
    storageUrl("posts/u1/p2.mp4"), // fichier d'un autre post
    storageUrl("posts/u1/p1_thumb.jpg"),
    storageUrl("users/u1/p1.mp4"),
    `http://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/posts%2Fu1%2Fp1.mp4?alt=media`,
    `https://evil.example/v0/b/${BUCKET}/o/posts%2Fu1%2Fp1.mp4?alt=media`,
    `https://firebasestorage.googleapis.com.evil.example/v0/b/${BUCKET}/o/posts%2Fu1%2Fp1.mp4?alt=media`,
    `https://firebasestorage.googleapis.com/v0/b/${BUCKET}/o/posts/u1/p1.mp4?alt=media`, // chemin non encodé : autre ressource
    "pas une url",
    "",
  ];
  for (const url of refused) assert.deepEqual(ingestPlan(post({ media: [{ type: "video", url }] }), "p1", BUCKET), { skip: "foreign-url" }, url);
  assert.deepEqual(ingestPlan(post({ media: [{ type: "video", url: 42 }] }), "p1", BUCKET), { skip: "foreign-url" });
});

test("plan : identifiants de post ou d'auteur invalides : rien", () => {
  assert.deepEqual(ingestPlan(post({ authorId: "a/b" }), "p1", BUCKET), { skip: "foreign-url" });
  assert.deepEqual(ingestPlan(post(), "p/1", BUCKET), { skip: "foreign-url" });
});

// ── requête Mux ───────────────────────────────────────────────────────────────────────────────

test("requête : entrée par URL, lecture publique, passthrough = id du post, qualité basic", () => {
  assert.deepEqual(assetRequest("https://x/v.mp4", "p1"), { inputs: [{ url: "https://x/v.mp4" }], playback_policies: ["public"], passthrough: "p1", video_quality: "basic" });
});

test("lecture : l'URL HLS vient de l'identifiant de lecture, qui est validé", () => {
  assert.equal(hlsUrlOf("AbC123xyz"), "https://stream.mux.com/AbC123xyz.m3u8");
  assert.ok(isPlaybackId("rR8P8mSaKDzz02TsftugTUdI00cQPJX00oy"));
  for (const bad of ["", "abc", "a/b123456", "a?b123456", "a b123456", "x".repeat(200), 12345678, undefined, null]) assert.equal(isPlaybackId(bad), false, String(bad));
});

// ── signature du webhook ──────────────────────────────────────────────────────────────────────

const SECRET = "whsec_test";
const NOW = 1_700_000_000_000;
const sign = (body: string, t = NOW / 1000, secret = SECRET) => `t=${t},v1=${createHmac("sha256", secret).update(`${t}.${body}`).digest("hex")}`;

test("signature : HMAC-SHA256 hexadécimal de « t.corps » avec le secret, dans la tolérance", () => {
  const body = '{"type":"video.asset.ready"}';
  assert.equal(verifySignature(sign(body), body, SECRET, NOW), true);
  assert.equal(verifySignature(sign(body), Buffer.from(body), SECRET, NOW), true);
  assert.equal(verifySignature(sign(body), body, ` ${SECRET}\n`, NOW), true, "secret rogné");
});

test("signature : corps modifié, mauvais secret, en-tête absent ou mal formé : refusée", () => {
  const body = '{"a":1}';
  assert.equal(verifySignature(sign(body), '{"a":2}', SECRET, NOW), false);
  assert.equal(verifySignature(sign(body, NOW / 1000, "autre"), body, SECRET, NOW), false);
  for (const header of [undefined, "", "garbage", `t=${NOW / 1000}`, "v1=abcd", `t=abc,v1=${"0".repeat(64)}`, `t=${NOW / 1000},v1=zz`, `t=${NOW / 1000},v1=${"0".repeat(64)}`, ["t=1,v1=2"]]) {
    assert.equal(verifySignature(header, body, SECRET, NOW), false, String(header));
  }
});

test("signature : sans secret configuré, rien ne passe", () => {
  const body = "{}";
  for (const secret of [undefined, "", "  "]) assert.equal(verifySignature(sign(body, NOW / 1000, secret ?? ""), body, secret, NOW), false);
});

test("signature : l'horodatage doit être à moins de 5 minutes (rejeu d'une capture ancienne refusé)", () => {
  const body = "{}";
  const at = (deltaMs: number) => sign(body, (NOW + deltaMs) / 1000);
  assert.equal(SIGNATURE_TOLERANCE_MS, 5 * 60 * 1000);
  assert.equal(verifySignature(at(-SIGNATURE_TOLERANCE_MS), body, SECRET, NOW), true);
  assert.equal(verifySignature(at(SIGNATURE_TOLERANCE_MS), body, SECRET, NOW), true);
  assert.equal(verifySignature(at(-SIGNATURE_TOLERANCE_MS - 1000), body, SECRET, NOW), false);
  assert.equal(verifySignature(at(SIGNATURE_TOLERANCE_MS + 1000), body, SECRET, NOW), false);
});

test("signature : plusieurs v1 (rotation de secret) : un seul valide suffit", () => {
  const body = "{}";
  const good = sign(body).split(",v1=")[1];
  assert.equal(verifySignature(`t=${NOW / 1000},v1=${"0".repeat(64)},v1=${good}`, body, SECRET, NOW), true);
});

// ── lecture de l'évènement ────────────────────────────────────────────────────────────────────

const ready = (data: Record<string, unknown> = {}) => ({ type: "video.asset.ready", id: "evt-1", data: { id: "asset-1", passthrough: "p1", status: "ready", playback_ids: [{ id: "PlayBack123", policy: "public" }], ...data } });

test("évènement : type, asset, post (passthrough) et identifiant de lecture public", () => {
  assert.deepEqual(parseEvent(ready()), { id: "evt-1", type: "video.asset.ready", assetId: "asset-1", postId: "p1", playbackId: "PlayBack123", errors: undefined });
});

test("évènement : champs absents ou invalides → undefined, jamais une valeur douteuse", () => {
  const e = parseEvent(ready({ passthrough: "a/b", playback_ids: [{ id: "bad/id", policy: "public" }, { id: "SignedOne1", policy: "signed" }] }));
  assert.equal(e?.postId, undefined);
  assert.equal(e?.playbackId, undefined);
  assert.equal(parseEvent(ready({ id: 5 }))?.assetId, undefined);
  assert.equal(parseEvent({ type: "video.asset.created", data: null })?.assetId, undefined);
});

test("évènement : sans type, ou pas un objet : illisible", () => {
  for (const body of [null, undefined, "x", 3, [], {}, { type: 3 }]) assert.equal(parseEvent(body), null, String(body));
});

test("évènement : les messages d'erreur d'un asset en échec sont repris, sans URL, bornés", () => {
  const e = parseEvent({ type: "video.asset.errored", id: "e", data: { id: "a", passthrough: "p1", errors: { type: "invalid_input", messages: [`Failed to download ${VIDEO_URL}`, 5, "x".repeat(500)] } } });
  assert.equal(e?.errors?.length, 2);
  assert.equal(e?.errors?.[0], "Failed to download <url>");
  assert.ok((e?.errors?.[1] ?? "").length <= 200);
});

// ── transitions d'état du média ───────────────────────────────────────────────────────────────

const video = (extra: Record<string, unknown> = {}) => ({ type: "video", url: VIDEO_URL, thumbnailUrl: "t.jpg", ...extra });
const written = (edit: { write: unknown[] } | { skip: string }) => ("write" in edit ? edit.write : assert.fail(`pas d'écriture : ${(edit as { skip: string }).skip}`));

test("réclamation : pose pending sur la vidéo, garde les autres champs ; refus si déjà prise en charge", () => {
  assert.deepEqual(written(claimVideo([video()])), [video({ muxStatus: "pending" })]);
  assert.deepEqual(claimVideo([video({ muxStatus: "pending" })]), { skip: "already-handled" });
  assert.deepEqual(claimVideo([video({ muxStatus: "error" })]), { skip: "already-handled" });
  assert.deepEqual(claimVideo([{ type: "photo", url: "u" }]), { skip: "no-video" });
  assert.deepEqual(claimVideo(undefined), { skip: "no-video" });
  assert.deepEqual(claimVideo("nope"), { skip: "no-video" });
});

test("levée : retire pending (appel Mux en échec, reprise à venir), jamais un état plus avancé", () => {
  assert.deepEqual(written(releaseClaim([video({ muxStatus: "pending" })])), [video()]);
  assert.deepEqual(releaseClaim([video({ muxStatus: "processing", muxAssetId: "a" })]), { skip: "not-pending" });
  assert.deepEqual(releaseClaim([video({ muxStatus: "ready", muxAssetId: "a" })]), { skip: "not-pending" });
  assert.deepEqual(releaseClaim([video()]), { skip: "not-pending" });
});

test("échec définitif de l'appel : pending → error, jamais un état plus avancé", () => {
  assert.deepEqual(written(failClaim([video({ muxStatus: "pending" })])), [video({ muxStatus: "error" })]);
  assert.deepEqual(failClaim([video({ muxStatus: "ready", muxAssetId: "a" })]), { skip: "not-pending" });
  assert.deepEqual(failClaim([video()]), { skip: "not-pending" });
});

test("asset créé : pending → processing avec l'id ; jamais par-dessus un ready ou un error arrivés avant", () => {
  assert.deepEqual(written(recordAsset([video({ muxStatus: "pending" })], "a1")), [video({ muxStatus: "processing", muxAssetId: "a1" })]);
  assert.deepEqual(recordAsset([video({ muxStatus: "ready", muxAssetId: "a1", playbackId: "P", hlsUrl: "h" })], "a1"), { skip: "not-pending" });
  assert.deepEqual(recordAsset([video({ muxStatus: "error", muxAssetId: "a1" })], "a1"), { skip: "not-pending" });
  assert.deepEqual(recordAsset([video({ muxStatus: "processing", muxAssetId: "a0" })], "a1"), { skip: "not-pending" });
});

test("prêt : renseigne playbackId et hlsUrl, garde l'URL directe et la vignette", () => {
  const out = written(markReady([video({ muxStatus: "processing", muxAssetId: "a1" })], "a1", "PlayBack123")) as Record<string, unknown>[];
  assert.deepEqual(out, [video({ muxStatus: "ready", muxAssetId: "a1", playbackId: "PlayBack123", hlsUrl: "https://stream.mux.com/PlayBack123.m3u8" })]);
});

test("prêt : l'évènement peut arriver avant l'écriture de l'id (pending sans asset) : il s'y rattache", () => {
  const out = written(markReady([video({ muxStatus: "pending" })], "a1", "PlayBack123")) as Record<string, unknown>[];
  assert.equal(out[0].muxAssetId, "a1");
  assert.equal(out[0].muxStatus, "ready");
});

test("prêt : rejeu sans effet ; asset en double (autre id) sur un post déjà prêt ou en cours : ignoré", () => {
  const done = [video({ muxStatus: "ready", muxAssetId: "a1", playbackId: "PlayBack123", hlsUrl: "https://stream.mux.com/PlayBack123.m3u8" })];
  assert.deepEqual(markReady(done, "a1", "PlayBack123"), { skip: "already-ready" });
  assert.deepEqual(markReady(done, "a2", "Other12345"), { skip: "no-match" });
  assert.deepEqual(markReady([video({ muxStatus: "processing", muxAssetId: "a1" })], "a2", "Other12345"), { skip: "no-match" });
});

test("prêt : post sans vidéo ou média illisible : pas de correspondance", () => {
  assert.deepEqual(markReady([{ type: "photo", url: "u" }], "a1", "PlayBack123"), { skip: "no-match" });
  assert.deepEqual(markReady(undefined, "a1", "PlayBack123"), { skip: "no-match" });
});

test("échec : error sur l'asset concerné, jamais par-dessus un ready", () => {
  assert.deepEqual(written(markErrored([video({ muxStatus: "processing", muxAssetId: "a1" })], "a1")), [video({ muxStatus: "error", muxAssetId: "a1" })]);
  assert.deepEqual(written(markErrored([video({ muxStatus: "pending" })], "a1")), [video({ muxStatus: "error", muxAssetId: "a1" })]);
  assert.deepEqual(markErrored([video({ muxStatus: "ready", muxAssetId: "a1", playbackId: "P", hlsUrl: "h" })], "a1"), { skip: "already-ready" });
  assert.deepEqual(markErrored([video({ muxStatus: "error", muxAssetId: "a1" })], "a1"), { skip: "already-error" });
  assert.deepEqual(markErrored([video({ muxStatus: "processing", muxAssetId: "a0" })], "a1"), { skip: "no-match" });
});

test("les transitions ne modifient jamais leur entrée", () => {
  const input = [video({ muxStatus: "pending" })];
  const copy = JSON.parse(JSON.stringify(input));
  markReady(input, "a1", "PlayBack123");
  recordAsset(input, "a1");
  markErrored(input, "a1");
  releaseClaim(input);
  assert.deepEqual(input, copy);
});
