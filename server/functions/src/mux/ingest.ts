import { type firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../runtime/firebase";
import { MuxRequestError } from "./client";
import { claimVideo, failClaim, type Edit, ingestPlan, recordAsset, releaseClaim } from "./mux";

export interface IngestDeps {
  /** Nom du bucket Storage du projet (les URL de téléchargement n'en portent qu'un). */
  bucket: () => string;
  /** Applique une transition au média de `posts/{postId}` (une transaction). null = écrit, sinon la raison de n'avoir rien écrit. */
  edit: (postId: string, edit: (media: unknown) => Edit) => Promise<string | null>;
  /** Crée l'asset Mux à partir de l'URL et renvoie son identifiant. */
  createAsset: (url: string, postId: string) => Promise<string>;
}

/**
 * posts/{postId} créé avec une vidéo → asset Mux (spec vidéo Mux §2 et §5). L'évènement ne fait pas foi : la vidéo est d'abord
 * RÉCLAMÉE dans le document (`muxStatus: "pending"`, transaction), si bien qu'une livraison double ou un rejeu ne crée jamais
 * deux assets. Erreur définitive de Mux : `error`, sans relance, la lecture directe continue. Erreur passagère (429, 5xx,
 * réseau) ou inattendue : réclamation levée et erreur relancée, `retry: true` à l'export rejoue. Le webhook `muxWebhook`
 * écrit ensuite `hlsUrl` ; s'il arrive avant `recordAsset`, il garde la main (l'état prêt n'est jamais écrasé).
 */
export const ingestHandler =
  ({ bucket, edit, createAsset }: IngestDeps) =>
  async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext): Promise<void> => {
    const { postId } = context.params;
    let bucketId: string;
    try {
      bucketId = bucket();
    } catch (e) {
      // Pas de bucket par défaut configuré : rejouer n'y changerait rien (et ce déclencheur écoute TOUS les posts, photos comprises).
      return logger.error("[Error] mux : bucket Storage par défaut introuvable, aucune vidéo ne sera envoyée à Mux", e);
    }
    const plan = ingestPlan(snap.data(), postId, bucketId);
    if ("skip" in plan) {
      if (plan.skip === "foreign-url") logger.warn(`[mux] post ${postId} : la vidéo n'est pas le fichier posts/{auteur}/{post}.mp4 de ${bucketId}, lecture directe conservée`);
      return;
    }
    const claimed = await edit(postId, claimVideo);
    if (claimed !== null) return logger.info(`[mux] post ${postId} : rien à faire (${claimed})`);
    let assetId: string;
    try {
      assetId = await createAsset(plan.url, postId);
    } catch (e) {
      if (e instanceof MuxRequestError && !e.retryable) {
        logger.error(`[Error] mux post ${postId} : ${e.message}, lecture directe conservée`);
        await edit(postId, failClaim);
        return;
      }
      logger.error(`[Error] mux post ${postId} : ${e instanceof Error ? e.message : "erreur inattendue"}, nouvelle tentative`);
      await edit(postId, releaseClaim).catch((releaseError) => logger.error(`[Error] mux post ${postId} : réclamation non levée`, releaseError));
      throw e;
    }
    const outcome = await edit(postId, (media) => recordAsset(media, assetId));
    logger.info(`[mux] post ${postId} : asset ${assetId} créé${outcome === null ? "" : ` (id déjà écrit par le webhook : ${outcome})`}`);
  };
