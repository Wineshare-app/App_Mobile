import { type Response } from "express";
import { logger, type Request } from "../runtime/firebase";

export interface WebhookEvent {
  id: string;
  type: string;
  data: { object: unknown };
}

export interface WebhookDeps {
  /** Vérifie la signature du corps brut ; lève si elle est fausse. */
  verify: (rawBody: Buffer, signature: string) => WebhookEvent;
  /** Relit les abonnements du client dans Stripe et écrit l'état Premium. */
  sync: (customerId: string, eventId: string) => Promise<void>;
  /** Passe un Fondateur au tarif Standard après sa 12e facture payée. */
  invoicePaid: (invoice: unknown) => Promise<void>;
}

const HANDLED = new Set([
  "checkout.session.completed",
  "customer.subscription.created",
  "customer.subscription.updated",
  "customer.subscription.deleted",
  "invoice.paid",
  "invoice.payment_failed",
]);

export function customerIdOf(object: unknown): string | null {
  const customer = (object as { customer?: unknown } | null)?.customer;
  const id = typeof customer === "string" ? customer : (customer as { id?: unknown } | null | undefined)?.id;
  return typeof id === "string" && id !== "" ? id : null;
}

/** Webhook Stripe : l'évènement ne sert que de signal, l'état écrit est celui relu dans Stripe (l'ordre d'arrivée est donc sans effet). */
export const webhookHandler =
  ({ verify, sync, invoicePaid }: WebhookDeps) =>
  async (request: Request, response: Response): Promise<void> => {
    if (request.method !== "POST") {
      response.status(405).set("Allow", "POST").send({ error: "method not allowed" });
      return;
    }
    let event: WebhookEvent;
    try {
      event = verify(request.rawBody, request.get("stripe-signature") ?? "");
    } catch (e) {
      logger.warn("[stripeWebhook] refusé : signature incorrecte ou secret non configuré", e);
      response.status(400).send({ error: "invalid signature" });
      return;
    }
    try {
      const customerId = customerIdOf(event.data.object);
      if (HANDLED.has(event.type) && customerId != null) {
        if (event.type === "invoice.paid") await invoicePaid(event.data.object);
        await sync(customerId, event.id);
      }
      response.status(200).send({ received: true });
    } catch (e) {
      logger.error(`[stripeWebhook] traitement impossible pour ${event.type} ${event.id}`, e);
      response.status(500).send({ error: "write failed" });
    }
  };
