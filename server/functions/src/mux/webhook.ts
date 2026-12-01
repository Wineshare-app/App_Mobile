import { type Response } from "express";
import { logger, type Request } from "../runtime/firebase";
import { type Edit, markErrored, markReady, parseEvent, verifySignature } from "./mux";

export interface WebhookDeps {
  /** Secret de signature `MUX_WEBHOOK_SECRET` (undefined s'il n'est pas configuré). */
  secret: () => string | undefined;
  /** Applique une transition au média de `posts/{postId}` (une transaction). null = écrit, sinon la raison de n'avoir rien écrit. */
  edit: (postId: string, edit: (media: unknown) => Edit) => Promise<string | null>;
  now: () => number;
}

/**
 * Webhook Mux (spec vidéo Mux §4) : 405 hors POST, 401 si `Mux-Signature` n'est pas le HMAC du corps brut avec le secret (ou
 * est hors tolérance, ou si le secret manque), 400 si le corps signé n'est pas un évènement, 200 pour un évènement traité ou
 * volontairement ignoré (autre type, asset sans `passthrough`, post disparu, rejeu : Mux réessaierait 24 h pour rien), 500 si
 * l'écriture échoue (Mux réessaie). Le corps est relu depuis `rawBody`, les octets signés, jamais depuis `request.body`.
 * Mux coupe chaque tentative à 5 s : une seule transaction Firestore, rien d'autre.
 */
export const webhookHandler =
  ({ secret, edit, now }: WebhookDeps) =>
  async (request: Request, response: Response): Promise<void> => {
    if (request.method !== "POST") {
      response.status(405).set("Allow", "POST").send({ error: "method not allowed" });
      return;
    }
    if (!verifySignature(request.get("Mux-Signature"), request.rawBody, secret(), now())) {
      logger.warn("[muxWebhook] refusé : signature incorrecte, périmée, ou secret non configuré");
      response.status(401).send({ error: "unauthorized" });
      return;
    }
    let body: unknown;
    try {
      body = JSON.parse(request.rawBody.toString("utf8"));
    } catch {
      body = undefined;
    }
    const event = parseEvent(body);
    if (event == null) {
      logger.warn("[muxWebhook] corps signé mais sans évènement lisible");
      response.status(400).send({ error: "invalid payload" });
      return;
    }
    const { type, id, assetId, postId, playbackId } = event;
    try {
      if (type === "video.asset.ready" || type === "video.asset.errored") {
        if (assetId == null || postId == null || (type === "video.asset.ready" && playbackId == null)) {
          logger.info(`[muxWebhook] ${type} ${id} ignoré : asset, passthrough ou identifiant de lecture inexploitable (asset créé hors de l'application ?)`);
        } else {
          if (type === "video.asset.errored") logger.error(`[Error] muxWebhook ${id} : asset ${assetId} du post ${postId} en échec : ${(event.errors ?? []).join("; ")}`);
          const outcome = await edit(postId, (media) => (type === "video.asset.ready" ? markReady(media, assetId, playbackId as string) : markErrored(media, assetId)));
          logger.info(`[muxWebhook] ${type} ${id} : post ${postId} ${outcome === null ? "mis à jour" : `inchangé (${outcome})`}`);
        }
      }
      response.status(200).send({ received: true });
    } catch (e) {
      logger.error(`[Error] muxWebhook : traitement impossible pour ${type} ${id}`, e);
      response.status(500).send({ error: "write failed" });
    }
  };
