import { createHmac, timingSafeEqual } from "node:crypto";
import { isValidTargetId } from "../stats/stats_keys";

/**
 * Vidéo Mux (spec vidéo Mux) — logique pure, sans Firebase ni réseau, testée par `mux.test.ts`.
 * Les champs Mux vivent dans l'élément `media` du post (un post = un média) et ne sont écrits que par l'Admin SDK :
 * `muxStatus` (`pending` → `processing` → `ready` | `error`), `muxAssetId`, `playbackId`, `hlsUrl`. Chaque transition renvoie
 * le nouveau tableau `media` à écrire, ou la raison pour laquelle il n'y a rien à écrire (rejeu, évènement périmé…).
 */

export type Media = Record<string, unknown>[];
export type Edit = { write: Media } | { skip: string };

const isRecord = (v: unknown): v is Record<string, unknown> => typeof v === "object" && v !== null && !Array.isArray(v);

/** Le tableau `media` d'un post si c'est bien une liste d'objets, sinon undefined (document malformé : rien n'est touché). */
const mediaOf = (media: unknown): Media | undefined => (Array.isArray(media) && media.every(isRecord) ? media : undefined);

/** Premier élément vidéo : un post n'en porte qu'un (`PublishController`). */
const firstVideo = (media: Media): number => media.findIndex((m) => m.type === "video");

const replaceAt = (media: Media, i: number, patch: Record<string, unknown>): Media => media.map((m, j) => (j === i ? { ...m, ...patch } : m));
const without = (item: Record<string, unknown>, key: string): Record<string, unknown> => Object.fromEntries(Object.entries(item).filter(([k]) => k !== key));

// ── plan d'ingestion ──────────────────────────────────────────────────────────────────────────

export type IngestPlan = { url: string } | { skip: string };

const STORAGE_HOST = "firebasestorage.googleapis.com";

/** L'URL de téléchargement Storage de `posts/{authorId}/{postId}.mp4` dans CE bucket, et rien d'autre. */
function isOwnVideoUrl(url: unknown, bucket: string, authorId: unknown, postId: string): boolean {
  if (typeof url !== "string" || !isValidTargetId(authorId) || !isValidTargetId(postId)) return false;
  let parsed: URL;
  try {
    parsed = new URL(url);
  } catch {
    return false;
  }
  return parsed.protocol === "https:" && parsed.host === STORAGE_HOST && parsed.pathname === `/v0/b/${bucket}/o/${encodeURIComponent(`posts/${authorId}/${postId}.mp4`)}`;
}

/**
 * Faut-il envoyer la vidéo de ce post à Mux, et avec quelle URL ? Seule l'URL de téléchargement du fichier que les règles
 * Storage réservent à l'auteur du post est acceptée : le client écrit librement `media[0].url`, et Mux (donc la facture)
 * irait chercher n'importe quelle adresse. Les posts du seed (URL externes) et les vidéos déjà prises en charge sont écartés.
 */
export function ingestPlan(post: unknown, postId: string, bucket: string): IngestPlan {
  if (!isRecord(post)) return { skip: "no-video" };
  if (post.seed === true) return { skip: "seed" };
  if (post.status !== "published") return { skip: "not-published" };
  const media = mediaOf(post.media);
  const i = media == null ? -1 : firstVideo(media);
  if (media == null || i < 0) return { skip: "no-video" };
  if (media[i].muxStatus !== undefined) return { skip: "already-handled" };
  return isOwnVideoUrl(media[i].url, bucket, post.authorId, postId) ? { url: media[i].url as string } : { skip: "foreign-url" };
}

/** Corps de `POST /video/v1/assets` : lecture publique, `passthrough` = id du post (le webhook y retrouve son post), qualité basic (échelle de débits réduite, encodage gratuit). */
export const assetRequest = (url: string, postId: string) => ({ inputs: [{ url }], playback_policies: ["public"], passthrough: postId, video_quality: "basic" });

// ── lecture ───────────────────────────────────────────────────────────────────────────────────

export const isPlaybackId = (v: unknown): v is string => typeof v === "string" && /^[A-Za-z0-9_-]{6,128}$/.test(v);
export const hlsUrlOf = (playbackId: string): string => `https://stream.mux.com/${playbackId}.m3u8`;

// ── signature du webhook ──────────────────────────────────────────────────────────────────────

/** Tolérance de l'horodatage `t` de `Mux-Signature` : celle des SDK Mux (5 minutes). */
export const SIGNATURE_TOLERANCE_MS = 5 * 60 * 1000;

/**
 * `Mux-Signature: t=<secondes>,v1=<hex>` : `v1` est le HMAC-SHA256 hexadécimal de `{t}.{corps brut}` avec le secret du webhook.
 * Comparaison à temps constant ; plusieurs `v1` (rotation du secret) : un seul valide suffit ; `t` hors tolérance : refusé
 * (rejeu d'une capture ancienne). Sans secret configuré, rien ne passe. Le secret est rogné (`echo x | secrets:set` y laisse un saut de ligne).
 */
export function verifySignature(header: unknown, rawBody: string | Buffer | undefined, secret: string | undefined, nowMs: number): boolean {
  const key = secret?.trim() ?? "";
  if (key === "" || typeof header !== "string" || rawBody == null) return false;
  const parts = header.split(",").map((p) => p.trim().split("="));
  const t = parts.find(([k]) => k === "t")?.[1] ?? "";
  const seconds = /^\d{1,12}$/.test(t) ? Number(t) : NaN;
  if (Number.isNaN(seconds) || Math.abs(nowMs - seconds * 1000) > SIGNATURE_TOLERANCE_MS) return false;
  const expected = createHmac("sha256", key).update(`${t}.`).update(typeof rawBody === "string" ? rawBody : Uint8Array.from(rawBody)).digest();
  return parts.some(([k, v]) => k === "v1" && /^[0-9a-f]{64}$/i.test(v ?? "") && timingSafeEqual(Uint8Array.from(Buffer.from(v, "hex")), Uint8Array.from(expected)));
}

// ── évènement du webhook ──────────────────────────────────────────────────────────────────────

export interface MuxEvent {
  id: string;
  type: string;
  assetId: string | undefined;
  /** `data.passthrough`, seulement s'il est utilisable comme identifiant de document. */
  postId: string | undefined;
  /** Premier identifiant de lecture PUBLIC valide. */
  playbackId: string | undefined;
  /** Messages d'erreur d'un asset en échec (journal seulement, jamais écrits dans le post : il est public). */
  errors: string[] | undefined;
}

const MESSAGE_MAX = 200;

/** Message d'erreur de Mux pour le journal : sans URL (celle d'une vidéo porte son jeton Storage), borné. */
export const cleanMessage = (m: string): string => m.replace(/https?:\/\/\S+/g, "<url>").slice(0, MESSAGE_MAX);

/** Lit un évènement Mux ; null si ce n'est pas un objet avec un `type`. Chaque champ douteux devient undefined. */
export function parseEvent(body: unknown): MuxEvent | null {
  if (!isRecord(body) || typeof body.type !== "string" || body.type === "") return null;
  const data = isRecord(body.data) ? body.data : {};
  const playback = Array.isArray(data.playback_ids) ? data.playback_ids.find((p) => isRecord(p) && p.policy === "public" && isPlaybackId(p.id)) : undefined;
  const messages = isRecord(data.errors) && Array.isArray(data.errors.messages) ? data.errors.messages.filter((m): m is string => typeof m === "string").map(cleanMessage) : undefined;
  return {
    id: typeof body.id === "string" ? body.id : "?",
    type: body.type,
    assetId: typeof data.id === "string" && data.id !== "" ? data.id : undefined,
    postId: isValidTargetId(data.passthrough) ? data.passthrough : undefined,
    playbackId: isRecord(playback) ? (playback.id as string) : undefined,
    errors: messages,
  };
}

// ── transitions d'état du média ───────────────────────────────────────────────────────────────

/** Le tableau `media` et l'indice de sa vidéo, ou la raison de s'arrêter. */
function videoOf(media: unknown): { list: Media; i: number } | { skip: string } {
  const list = mediaOf(media);
  const i = list == null ? -1 : firstVideo(list);
  return list != null && i >= 0 ? { list, i } : { skip: "no-video" };
}

/** Réclame la vidéo avant l'appel Mux : deux livraisons du même évènement ne créent qu'un asset. */
export function claimVideo(media: unknown): Edit {
  const v = videoOf(media);
  if ("skip" in v) return v;
  return v.list[v.i].muxStatus === undefined ? { write: replaceAt(v.list, v.i, { muxStatus: "pending" }) } : { skip: "already-handled" };
}

/** Retire la réclamation quand l'appel Mux a échoué pour une raison passagère : la reprise pourra la reprendre. */
export function releaseClaim(media: unknown): Edit {
  const v = videoOf(media);
  if ("skip" in v || v.list[v.i].muxStatus !== "pending") return { skip: "not-pending" };
  return { write: v.list.map((m, j) => (j === v.i ? without(m, "muxStatus") : m)) };
}

/** L'appel Mux a échoué pour une raison définitive (clé refusée, entrée invalide) : pending → error, la lecture directe continue et le post n'est pas retenté. */
export function failClaim(media: unknown): Edit {
  const v = videoOf(media);
  if ("skip" in v || v.list[v.i].muxStatus !== "pending") return { skip: "not-pending" };
  return { write: replaceAt(v.list, v.i, { muxStatus: "error" }) };
}

/** Asset créé : pending → processing. Jamais par-dessus un `ready` ou un `error` (le webhook a pu arriver avant). */
export function recordAsset(media: unknown, assetId: string): Edit {
  const v = videoOf(media);
  if ("skip" in v || v.list[v.i].muxStatus !== "pending") return { skip: "not-pending" };
  return { write: replaceAt(v.list, v.i, { muxStatus: "processing", muxAssetId: assetId }) };
}

/** L'élément que concerne l'évènement : celui qui porte cet asset, sinon la vidéo réclamée dont l'id n'est pas encore écrit (évènement arrivé avant `recordAsset`). */
function targetOf(media: unknown, assetId: string): { list: Media; i: number } | undefined {
  const list = mediaOf(media);
  if (list == null) return undefined;
  const own = list.findIndex((m) => m.muxAssetId === assetId);
  if (own >= 0) return { list, i: own };
  const i = firstVideo(list);
  return i >= 0 && list[i].muxAssetId === undefined && list[i].muxStatus !== undefined ? { list, i } : undefined;
}

/** `video.asset.ready` : renseigne `playbackId` et `hlsUrl`. Rejeu sans effet ; asset en double (autre id) ignoré. */
export function markReady(media: unknown, assetId: string, playbackId: string): Edit {
  const t = targetOf(media, assetId);
  if (t == null) return { skip: "no-match" };
  if (t.list[t.i].muxStatus === "ready") return { skip: "already-ready" };
  return { write: replaceAt(t.list, t.i, { muxStatus: "ready", muxAssetId: assetId, playbackId, hlsUrl: hlsUrlOf(playbackId) }) };
}

/** `video.asset.errored` : la lecture directe continue. N'écrase jamais un `ready`. */
export function markErrored(media: unknown, assetId: string): Edit {
  const t = targetOf(media, assetId);
  if (t == null) return { skip: "no-match" };
  const status = t.list[t.i].muxStatus;
  if (status === "ready") return { skip: "already-ready" };
  if (status === "error") return { skip: "already-error" };
  return { write: replaceAt(t.list, t.i, { muxStatus: "error", muxAssetId: assetId }) };
}
