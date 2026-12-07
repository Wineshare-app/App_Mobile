import { defineSecret, defineString, SecretParam } from "firebase-functions/params";
import { ALGOLIA_APP_ID_DEFAULT } from "../search/records";

export const MAILER_API_KEY = defineSecret("MAILER_API_KEY");
export const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");
export const STRIPE_WEBHOOK_SECRET = defineSecret("STRIPE_WEBHOOK_SECRET");
export const ALGOLIA_ADMIN_KEY = defineSecret("ALGOLIA_ADMIN_KEY");
export const MUX_TOKEN_ID = defineSecret("MUX_TOKEN_ID");
export const MUX_TOKEN_SECRET = defineSecret("MUX_TOKEN_SECRET");
export const MUX_WEBHOOK_SECRET = defineSecret("MUX_WEBHOOK_SECRET");
export const RECAPTCHA_SECRET = defineSecret("RECAPTCHA_SECRET");
// Déclaré ici (chargé au déploiement) et non dans `search/store.ts` (chargé à la première invocation) : la valeur par
// défaut n'est injectée dans l'environnement de la fonction que pour un paramètre connu du déploiement.
export const ALGOLIA_APP_ID = defineString("ALGOLIA_APP_ID", { default: ALGOLIA_APP_ID_DEFAULT });

// Identifiants Stripe non secrets, propres à chaque mode (test, réel) : dans functions/.env.<projet>.
export const STRIPE_PRICE_FOUNDER = defineString("STRIPE_PRICE_FOUNDER", { default: "" });
export const STRIPE_PRICE_MONTHLY = defineString("STRIPE_PRICE_MONTHLY", { default: "" });
export const STRIPE_PRICE_ANNUAL = defineString("STRIPE_PRICE_ANNUAL", { default: "" });
export const STRIPE_TAX_RATE = defineString("STRIPE_TAX_RATE", { default: "" });
export const SITE_URL = defineString("SITE_URL", { default: "https://www.wineshare.fr" });

export const MAILER_SECRET_PARAMS: SecretParam[] = [MAILER_API_KEY];

export const STRIPE_SECRET_PARAMS: SecretParam[] = [STRIPE_SECRET_KEY];

export const STRIPE_WEBHOOK_SECRET_PARAMS: SecretParam[] = [STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET];

export const ALGOLIA_SECRET_PARAMS: SecretParam[] = [ALGOLIA_ADMIN_KEY];

export const MUX_SECRET_PARAMS: SecretParam[] = [MUX_TOKEN_ID, MUX_TOKEN_SECRET];

export const MUX_WEBHOOK_SECRET_PARAMS: SecretParam[] = [MUX_WEBHOOK_SECRET];

export const RECAPTCHA_SECRET_PARAMS: SecretParam[] = [RECAPTCHA_SECRET];

/**
 * Valeur d'un secret Secret Manager, sans espaces autour. Une fonction ne lit un secret que si elle le déclare dans ses
 * options (`secrets`) : sinon la valeur est absente et l'appel lève une erreur qui nomme le secret. `secrets_guard.test.ts`
 * vérifie, pour chaque fonction exportée, que tout secret lu par son code est déclaré.
 */
export function readSecret(secret: SecretParam): string {
  let value: string | undefined;
  try {
    value = secret.value()?.trim();
  } catch {
    value = undefined;
  }
  if (!value) {
    throw new Error(`Secret ${secret.name} absent : il doit exister dans Secret Manager et être déclaré dans les options (secrets) de la fonction.`);
  }
  return value;
}


