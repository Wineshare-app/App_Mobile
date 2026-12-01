import { type HttpHandler } from "./v2";

type Body = Record<string, unknown>;

/** Longueurs maximales (caractères, avant échappement) des champs du formulaire de contact ; 254 = longueur maximale d'une adresse e-mail. */
const MAX = { name: 100, email: 254, subject: 200, message: 5000, captcha: 4096 };

/**
 * Base de la landing d'après la variable d'environnement `LANDING_URL` : origine et chemin, sans barre finale ni query.
 * null = endpoints fermés : variable absente ou vide (la landing n'existe pas encore), ou valeur qui n'est pas une URL https — on ferme
 * plutôt que de poser n'importe quoi dans le lien d'un e-mail officiel.
 */
export function landingBase(raw: string): string | null {
  let url: URL;
  try {
    url = new URL(raw.trim());
  } catch {
    return null;
  }
  return url.protocol === "https:" ? (url.origin + url.pathname).replace(/\/+$/, "") : null;
}

export const escapeHtml = (text: string): string => text.replace(/[&<>"']/g, (char) => `&#${char.charCodeAt(0)};`);

/** Champ de formulaire : chaîne (nombre et booléen convertis ; absent, objet ou tableau = vide), bornée PUIS échappée. */
const field = (value: unknown, max: number): string =>
  escapeHtml((typeof value === "string" ? value : typeof value === "number" || typeof value === "boolean" ? String(value) : "").slice(0, max));

/**
 * Formulaire de contact (`onSendLandingPageMail`) : le handler pose `name`, `email`, `subject` et `message` tels quels dans le
 * HTML de l'e-mail (template/email_landing_page.ts). Seuls ces quatre champs passent, en texte borné et échappé.
 * Adresse absente ou vide : `undefined`, pour que le handler refuse comme avant (« No email found inside request »).
 */
export function contactBody(body: Body): Body {
  return {
    name: field(body.name, MAX.name),
    email: field(body.email, MAX.email) || undefined,
    subject: field(body.subject, MAX.subject),
    message: field(body.message, MAX.message),
    ...captcha(body),
  };
}

/**
 * Jeton reCAPTCHA envoyé par les formulaires sous `token` : transmis sous `captcha` (chaîne non vide, bornée), vérifié puis
 * retiré par runtime/recaptcha.ts avant le handler. Absent ou d'un autre type : aucun champ, la vérification refuse.
 */
function captcha(body: Body): Body {
  const token = body.token;
  return typeof token === "string" && token !== "" ? { captcha: token.slice(0, MAX.captcha) } : {};
}

/**
 * Demande de suppression de compte (`onSendLandingPageMailDeleteAccount`) : le handler met `urlPath`, fourni par l'appelant,
 * dans le lien de l'e-mail officiel (template/email_delete_account.ts) — un tiers y poserait son propre site et recevrait le
 * jeton de suppression. `urlPath` est donc TOUJOURS la landing déclarée au déploiement.
 * `email` sert d'adresse du destinataire et s'écrit dans `accountDeletionRequests` : une chaîne non vide d'au plus 254
 * caractères, sinon `undefined` (le handler refuse avant toute écriture).
 */
export function deletionRequestBody(body: Body, base: string): Body {
  const email = body.email;
  return { email: typeof email === "string" && email !== "" && email.length <= MAX.email ? email : undefined, urlPath: base, ...captcha(body) };
}

/**
 * Enveloppe des trois endpoints de la landing (handlers du skeleton, non modifiables, sans aucun appelant dans les dépôts).
 * `LANDING_URL` vide ou invalide : 404 sans appeler `run`. Sinon `rewrite`, s'il est fourni, remplace le corps de la requête
 * avant `run`. La valeur se lit à chaque requête, jamais au chargement du module.
 */
export const landingGate =
  (landingUrl: () => string) =>
  (run: HttpHandler, rewrite?: (body: Body, base: string) => Body): HttpHandler =>
  async (request, response) => {
    const base = landingBase(landingUrl());
    if (base == null) {
      response.status(404).send({ error: "not found" });
      return;
    }
    if (rewrite) request.body = rewrite(typeof request.body === "object" && request.body !== null ? request.body : {}, base);
    await run(request, response);
  };

/**
 * `LANDING_URL` (URL https de la landing) se pose dans `functions/.env.<projet>`, le fichier dotenv que le déploiement injecte tel
 * quel dans l'environnement des fonctions. Absente = endpoints fermés. Ce n'est PAS un paramètre déclaré (`defineString`) : un
 * déploiement non interactif échoue sur tout paramètre déclaré absent du dotenv, valeur par défaut ou non, et plus aucun
 * correctif ne partirait tant que chaque poste n'a pas ajouté la ligne.
 */
export const landingEndpoint = landingGate(() => process.env.LANDING_URL ?? "");
