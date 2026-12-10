import { defineSecret, defineString, SecretParam } from "firebase-functions/params";
import { ALGOLIA_APP_ID_DEFAULT } from "../search/records";

export const MAILER_API_KEY = defineSecret("MAILER_API_KEY");
export const REVENUECAT_WEBHOOK_AUTH = defineSecret("REVENUECAT_WEBHOOK_AUTH");
export const ALGOLIA_ADMIN_KEY = defineSecret("ALGOLIA_ADMIN_KEY");
export const MUX_TOKEN_ID = defineSecret("MUX_TOKEN_ID");
export const MUX_TOKEN_SECRET = defineSecret("MUX_TOKEN_SECRET");
export const MUX_WEBHOOK_SECRET = defineSecret("MUX_WEBHOOK_SECRET");
export const RECAPTCHA_SECRET = defineSecret("RECAPTCHA_SECRET");
// Déclaré ici (chargé au déploiement) et non dans `search/store.ts` (chargé à la première invocation) : la valeur par
// défaut n'est injectée dans l'environnement de la fonction que pour un paramètre connu du déploiement.
export const ALGOLIA_APP_ID = defineString("ALGOLIA_APP_ID", { default: ALGOLIA_APP_ID_DEFAULT });

export const MAILER_SECRET_PARAMS: SecretParam[] = [MAILER_API_KEY];

export const REVENUECAT_WEBHOOK_SECRET_PARAMS: SecretParam[] = [REVENUECAT_WEBHOOK_AUTH];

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


