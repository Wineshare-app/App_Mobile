import { RECAPTCHA_SECRET, readSecret } from "../config/secrets";
import { logger } from "./firebase";
import { clientIp } from "./rate_limit";
import { type HttpHandler } from "./v2";

/**
 * Vérification serveur du reCAPTCHA (v2, case à cocher) des formulaires de la landing. Le contrôle du navigateur
 * (`grecaptcha.getResponse()`) se contourne en une requête directe : seul l'avis de Google sur le jeton fait foi.
 *
 * Seul un refus explicite bloque : jeton absent, ou jugé invalide ou expiré par Google. Une vérification impossible
 * (Google injoignable, réponse illisible, secret absent ou refusé par Google) laisse passer le formulaire, avec une erreur
 * au journal : une panne ou un réglage ne coupe jamais les formulaires, qui restent soumis à la limite de débit.
 */
export const SITEVERIFY_URL = "https://www.google.com/recaptcha/api/siteverify";

export type Verdict = "valid" | "invalid" | "unavailable";
type Verify = (token: string | undefined, secret: string, remoteIp: string) => Promise<Verdict>;

/** Codes d'erreur de Google qui désignent la configuration (le secret, la requête), pas le jeton de l'utilisateur. */
const CONFIG_ERRORS = new Set(["missing-input-secret", "invalid-input-secret", "bad-request"]);

/** Avis de Google sur le jeton. */
export async function verifyRecaptcha(
  token: string | undefined,
  secret: string,
  remoteIp: string,
  fetchFn: typeof fetch = fetch
): Promise<Verdict> {
  if (typeof token !== "string" || token.trim() === "") return "invalid";
  const body = new URLSearchParams({ secret, response: token });
  if (remoteIp) body.append("remoteip", remoteIp);
  try {
    const res = await fetchFn(SITEVERIFY_URL, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: body.toString(),
    });
    if (!res.ok) return "unavailable";
    const data = (await res.json()) as { success?: unknown; "error-codes"?: unknown };
    if (data?.success === true) return "valid";
    const codes = Array.isArray(data?.["error-codes"]) ? (data["error-codes"] as unknown[]) : [];
    return codes.some((c) => typeof c === "string" && CONFIG_ERRORS.has(c)) ? "unavailable" : "invalid";
  } catch {
    return "unavailable";
  }
}

/**
 * Enveloppe d'un point d'entrée de formulaire : lit le jeton posé sous `captcha` par runtime/landing_guard.ts, le fait
 * vérifier et le retire du corps. Refus explicite : 403, sans appel au handler. Vérification impossible : le handler est
 * appelé, et l'erreur est journalisée.
 */
export const recaptchaGate =
  (secret: () => string, verify: Verify = verifyRecaptcha) =>
  (run: HttpHandler): HttpHandler =>
  async (request, response) => {
    const body = typeof request.body === "object" && request.body !== null ? request.body : {};
    const token = typeof body.captcha === "string" ? body.captcha : undefined;
    delete body.captcha;
    let verdict: Verdict;
    try {
      verdict = await verify(token, secret(), clientIp(request));
    } catch (error) {
      logger.error(`Vérification reCAPTCHA impossible : ${error instanceof Error ? error.message : "erreur inconnue"}`);
      verdict = "unavailable";
    }
    if (verdict === "invalid") {
      logger.warn("Formulaire de la landing refusé : reCAPTCHA absent ou invalide.");
      response.status(403).send({ error: "captcha" });
      return;
    }
    if (verdict === "unavailable") logger.error("Vérification reCAPTCHA indisponible : formulaire accepté sans vérification.");
    await run(request, response);
  };

/** Enveloppe des formulaires de la landing, avec le secret `RECAPTCHA_SECRET` (déclaré par chaque fonction qui l'utilise). */
export const landingRecaptcha = recaptchaGate(() => readSecret(RECAPTCHA_SECRET));
