import { REVENUECAT_WEBHOOK_AUTH, readSecret } from "../../config/secrets";
import { acceptSandbox, applyTransfer, applyUpdate } from "../../premium/store";
import { webhookHandler } from "../../premium/webhook";

/** Webhook RevenueCat (abonnement Premium pro) : branche le secret, la configuration et l'écriture Firestore sur le handler testé. */
export default webhookHandler({ secret: () => readSecret(REVENUECAT_WEBHOOK_AUTH), apply: applyUpdate, acceptSandbox, applyTransfer, now: Date.now });
