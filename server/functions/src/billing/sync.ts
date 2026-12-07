import { logger } from "../runtime/firebase";
import { applyUpdate } from "../premium/store";
import { accessOf, mustMoveToStandard } from "./billing";
import { type StripeClient, confirmFounderPlace, priceOf, subscriptionsOf, viewOf } from "./gateway";

/** Écrit sur le compte et ses fiches l'état Premium relu dans Stripe. */
export async function syncCustomer(stripe: StripeClient, customerId: string, eventId: string): Promise<void> {
  const customer = await stripe.customers.retrieve(customerId);
  const uid = customer.deleted ? undefined : customer.metadata.uid;
  if (customer.deleted || !uid) {
    logger.warn(`[stripeWebhook] client ${customerId} supprimé ou sans uid : ignoré`);
    return;
  }
  // Date prise AVANT la lecture : une synchronisation plus lente, partie d'un état plus ancien, sera écartée.
  const readAt = Date.now();
  const access = accessOf((await subscriptionsOf(stripe, customerId)).map(viewOf), readAt);
  await applyUpdate({
    uid,
    sub: { ...access, store: "STRIPE", environment: customer.livemode ? "PRODUCTION" : "SANDBOX", lastEventMs: readAt, lastEventId: eventId },
  });
  if (access.founder) await confirmFounderPlace(uid);
}

/** Tarif Fondateur garanti 12 mois payés : après la 12e facture, la suivante est au tarif Standard mensuel, sans prorata. */
export async function moveFounderToStandard(stripe: StripeClient, invoice: unknown): Promise<void> {
  const ref = (invoice as { parent?: { subscription_details?: { subscription?: string | { id: string } } } }).parent?.subscription_details?.subscription;
  if (ref == null) return;
  const subscription = await stripe.subscriptions.retrieve(typeof ref === "string" ? ref : ref.id);
  const item = subscription.items.data[0];
  if (item.price.id !== priceOf("founder")) return;
  const invoices = await stripe.invoices.list({ subscription: subscription.id, status: "paid", limit: 100 });
  // Les factures à 0 € (essai) ne comptent pas.
  if (!mustMoveToStandard(true, invoices.data.filter((i) => i.amount_paid > 0).length)) return;
  await stripe.subscriptions.update(subscription.id, { items: [{ id: item.id, price: priceOf("monthly") }], proration_behavior: "none" });
  logger.info(`[stripeWebhook] abonnement ${subscription.id} : passage au tarif Standard`);
}
