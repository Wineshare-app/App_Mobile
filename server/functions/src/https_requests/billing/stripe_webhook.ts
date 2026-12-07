import { STRIPE_WEBHOOK_SECRET, readSecret } from "../../config/secrets";
import { stripeClient } from "../../billing/gateway";
import { moveFounderToStandard, syncCustomer } from "../../billing/sync";
import { webhookHandler } from "../../billing/webhook";

/** Webhook Stripe : branche les secrets et les écritures sur le handler testé (`billing/webhook.ts`). */
export default webhookHandler({
  verify: (rawBody, signature) => stripeClient().webhooks.constructEvent(rawBody.toString("utf8"), signature, readSecret(STRIPE_WEBHOOK_SECRET)),
  sync: (customerId, eventId) => syncCustomer(stripeClient(), customerId, eventId),
  invoicePaid: (invoice) => moveFounderToStandard(stripeClient(), invoice),
});
