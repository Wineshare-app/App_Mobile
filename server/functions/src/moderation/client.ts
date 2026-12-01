import type { ModerationCategory } from "./moderation";

/**
 * Appel de l'API REST Google Cloud Natural Language `documents:moderateText` (`fetch` natif de Node, aucun SDK). `retryable` dit
 * à l'appelant si rejouer a un sens : 429, 5xx, réseau, délai et jeton introuvable oui ; 4xx (API non activée, droit manquant,
 * entrée invalide) et réponse inutilisable non. Aucun message d'erreur ne porte le texte modéré, le jeton ni le corps de la réponse.
 */
export class ModerationRequestError extends Error {
  constructor(message: string, readonly retryable: boolean) {
    super(message);
    this.name = "ModerationRequestError";
  }
}

const MODERATE_URL = "https://language.googleapis.com/v1/documents:moderateText";
const TIMEOUT_MS = 8_000;

export interface ModerateTextParams {
  fetchFn?: typeof fetch;
  /** Jeton d'accès OAuth du compte de service de la fonction (portée cloud-platform). */
  getToken: () => Promise<string>;
  text: string;
}

/** Les catégories bien formées de la réponse : un nom, une confiance numérique entre 0 et 1. Le reste est ignoré. */
function categoriesOf(body: unknown): ModerationCategory[] {
  const list = (body as { moderationCategories?: unknown } | null)?.moderationCategories;
  if (!Array.isArray(list)) return [];
  return list.flatMap((c: unknown) => {
    const { name, confidence } = (typeof c === "object" && c !== null ? c : {}) as { name?: unknown; confidence?: unknown };
    return typeof name === "string" && typeof confidence === "number" && confidence >= 0 && confidence <= 1 ? [{ name, confidence }] : [];
  });
}

/** Note le texte par catégorie. Lève `ModerationRequestError` à la moindre panne (l'appelant décide quoi faire d'un message non noté). */
export async function moderateText({ fetchFn = fetch, getToken, text }: ModerateTextParams): Promise<ModerationCategory[]> {
  let token: string;
  try {
    token = await getToken();
  } catch {
    throw new ModerationRequestError("Natural Language : jeton d'accès introuvable", true);
  }
  let response: Response;
  try {
    response = await fetchFn(MODERATE_URL, {
      method: "POST",
      headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
      body: JSON.stringify({ document: { type: "PLAIN_TEXT", content: text } }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
  } catch (e) {
    throw new ModerationRequestError(`Natural Language : appel impossible (${e instanceof Error ? e.name : "erreur réseau"})`, true);
  }
  if (!response.ok) throw new ModerationRequestError(`Natural Language : HTTP ${response.status}`, response.status === 429 || response.status >= 500);
  const body: unknown = await response.json().catch(() => undefined);
  if (body === undefined) throw new ModerationRequestError(`Natural Language : HTTP ${response.status} sans JSON lisible`, false);
  return categoriesOf(body);
}
