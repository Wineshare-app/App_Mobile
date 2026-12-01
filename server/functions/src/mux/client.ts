import { assetRequest, cleanMessage } from "./mux";

/**
 * Appel de l'API REST Mux (Basic, `fetch` natif de Node 22, aucun SDK). `retryable` dit à l'appelant si rejouer a un sens :
 * 429, 5xx, réseau et délai oui ; 4xx (clé refusée, entrée invalide) et réponse inutilisable non (rejouer ne changerait rien,
 * ou créerait un doublon). Aucun message d'erreur ne porte le jeton, son secret, ni l'URL envoyée (elle contient un jeton Storage).
 */
export class MuxRequestError extends Error {
  constructor(message: string, readonly retryable: boolean) {
    super(message);
    this.name = "MuxRequestError";
  }
}

const ASSETS_URL = "https://api.mux.com/video/v1/assets";
const TIMEOUT_MS = 20_000;

export interface CreateAssetParams {
  fetchFn?: typeof fetch;
  tokenId: string | undefined;
  tokenSecret: string | undefined;
  url: string;
  postId: string;
}

/** Corps d'erreur de Mux : `{ error: { type, messages: [...] } }`. */
function muxMessage(body: unknown): string {
  const messages = (body as { error?: { messages?: unknown } } | null)?.error?.messages;
  return Array.isArray(messages) ? cleanMessage(messages.filter((m): m is string => typeof m === "string").join("; ")) : "";
}

/** Crée l'asset à partir de l'URL et renvoie son identifiant. */
export async function createAsset({ fetchFn = fetch, tokenId, tokenSecret, url, postId }: CreateAssetParams): Promise<string> {
  const id = tokenId?.trim() ?? "";
  const secret = tokenSecret?.trim() ?? "";
  if (id === "" || secret === "") throw new MuxRequestError("Mux : MUX_TOKEN_ID ou MUX_TOKEN_SECRET non configuré", false);
  let response: Response;
  try {
    response = await fetchFn(ASSETS_URL, {
      method: "POST",
      headers: { Authorization: `Basic ${Buffer.from(`${id}:${secret}`).toString("base64")}`, "Content-Type": "application/json" },
      body: JSON.stringify(assetRequest(url, postId)),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
  } catch (e) {
    throw new MuxRequestError(`Mux : appel impossible (${e instanceof Error ? e.name : "erreur réseau"})`, true);
  }
  const body: unknown = await response.json().catch(() => undefined);
  if (!response.ok) {
    const detail = muxMessage(body);
    throw new MuxRequestError(`Mux : HTTP ${response.status}${detail === "" ? "" : ` (${detail})`}`, response.status === 429 || response.status >= 500);
  }
  const assetId = (body as { data?: { id?: unknown } } | undefined)?.data?.id;
  if (typeof assetId !== "string" || assetId === "") throw new MuxRequestError(`Mux : HTTP ${response.status} sans identifiant d'asset`, false);
  return assetId;
}
