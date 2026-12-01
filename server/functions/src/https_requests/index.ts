import { onRequest } from "firebase-functions/v2/https";
import { MAILER_SECRET_PARAMS, MUX_WEBHOOK_SECRET_PARAMS, RECAPTCHA_SECRET_PARAMS, REVENUECAT_WEBHOOK_SECRET_PARAMS } from "../config/secrets";
import { requestAdapter } from "../runtime/v2";
import { contactBody, deletionRequestBody, landingEndpoint } from "../runtime/landing_guard";
import { limitRequest } from "../runtime/rate_limit";
import { landingRecaptcha } from "../runtime/recaptcha";

/** Start Skeleton Part */
// Endpoints de la landing : fermés (404) tant que la variable d'environnement LANDING_URL est absente ou vide — elle se pose dans
// functions/.env.<projet>, le fichier dotenv du déploiement —, puis limités à 10 requêtes par minute et par adresse IP (défaut de
// runtime/rate_limit.ts), le tout AVANT le handler, qui répond 200 dès sa première ligne. Le corps des deux formulaires est
// réécrit par runtime/landing_guard.ts (texte échappé, lien de l'e-mail figé sur la landing), puis leur jeton reCAPTCHA est
// vérifié auprès de Google (runtime/recaptcha.ts) : 403 sans appel au handler s'il est absent ou refusé.
export const onSendLandingPageMail = onRequest(
  { secrets: [...MAILER_SECRET_PARAMS, ...RECAPTCHA_SECRET_PARAMS] },
  landingEndpoint(limitRequest("onSendLandingPageMail", landingRecaptcha(requestAdapter("https_requests/landing_page/on_send_landing_page_mail"))), contactBody)
);
export const onSendLandingPageMailDeleteAccount = onRequest(
  { secrets: [...MAILER_SECRET_PARAMS, ...RECAPTCHA_SECRET_PARAMS] },
  landingEndpoint(limitRequest("onSendLandingPageMailDeleteAccount", landingRecaptcha(requestAdapter("https_requests/landing_page/on_send_landing_page_mail_delete_account"))), deletionRequestBody)
);
export const deleteAccountByEmail = onRequest(
  { secrets: MAILER_SECRET_PARAMS },
  landingEndpoint(limitRequest("deleteAccountByEmail", requestAdapter("https_requests/landing_page/delete_account_by_email")))
);
/** End Skeleton Part */
//---------------------------------------------------//

//---------------------------------------------------//

// Les deux webhooks n'ont PAS de limite de débit : chaque requête est authentifiée avant tout traitement (secret de l'en-tête
// Authorization pour RevenueCat, signature HMAC du corps pour Mux), et leurs rafales sont légitimes (renouvellements groupés,
// plusieurs évènements par vidéo) : une limite par adresse IP compterait ensemble tous les évènements du fournisseur, et un 429
// les retarderait ou les perdrait.

/** Abonnement Premium pro (spec Premium) : webhook RevenueCat, écrit l'état Premium sur la fiche */
export const revenueCatWebhook = onRequest({ secrets: REVENUECAT_WEBHOOK_SECRET_PARAMS }, requestAdapter("https_requests/premium/revenuecat_webhook"));

/** Vidéo Mux (spec vidéo Mux) : webhook Mux, écrit `hlsUrl` sur le média du post quand l'asset est prêt */
export const muxWebhook = onRequest({ secrets: MUX_WEBHOOK_SECRET_PARAMS }, requestAdapter("https_requests/mux/mux_webhook"));
