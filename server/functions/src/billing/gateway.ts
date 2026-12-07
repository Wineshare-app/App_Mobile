import Stripe = require("stripe");
import { firestore } from "firebase-admin";
import { SITE_URL, STRIPE_PRICE_ANNUAL, STRIPE_PRICE_FOUNDER, STRIPE_PRICE_MONTHLY, STRIPE_SECRET_KEY, STRIPE_TAX_RATE, readSecret } from "../config/secrets";
import { type Plan, type SubscriptionView, reserveFounder } from "./billing";
import { cancelSubscriptionsOf } from "./cancel";

/**
 * Accès à Stripe et aux documents de facturation. `billing_customers/{uid}` et `billing/founders` ne sont ouverts par aucune
 * règle Firestore : seul l'Admin SDK les lit et les écrit (un client ne peut pas s'attribuer le compte Stripe d'un autre).
 */

export const stripeClient = () => new Stripe(readSecret(STRIPE_SECRET_KEY));
export type StripeClient = ReturnType<typeof stripeClient>;

export const priceOf = (plan: Plan): string => ({ founder: STRIPE_PRICE_FOUNDER, monthly: STRIPE_PRICE_MONTHLY, annual: STRIPE_PRICE_ANNUAL })[plan].value();
export const taxRate = (): string => STRIPE_TAX_RATE.value();
export const siteUrl = (): string => SITE_URL.value().replace(/\/+$/, "");

const customerRef = (uid: string) => firestore().collection("billing_customers").doc(uid);

export async function findCustomerId(uid: string): Promise<string | null> {
  const id = (await customerRef(uid).get()).get("customerId");
  return typeof id === "string" && id !== "" ? id : null;
}

/** Le client Stripe du compte, créé au premier paiement ; la clé d'idempotence évite deux clients pour deux clics. */
export async function ensureCustomerId(stripe: StripeClient, uid: string, email: string | undefined): Promise<string> {
  const existing = await findCustomerId(uid);
  if (existing != null) return existing;
  const customer = await stripe.customers.create({ email, metadata: { uid }, preferred_locales: ["fr"] }, { idempotencyKey: `customer-${uid}` });
  await customerRef(uid).set({ customerId: customer.id });
  return customer.id;
}

export async function subscriptionsOf(stripe: StripeClient, customerId: string) {
  return (await stripe.subscriptions.list({ customer: customerId, status: "all", limit: 100 })).data;
}

export type StripeSubscription = Awaited<ReturnType<typeof subscriptionsOf>>[number];

export function viewOf(subscription: StripeSubscription): SubscriptionView {
  const item = subscription.items.data[0];
  return {
    status: subscription.status,
    periodStartMs: item.current_period_start * 1000,
    periodEndMs: item.current_period_end * 1000,
    cancelling: subscription.cancel_at_period_end || subscription.cancel_at != null,
    // La métadonnée, et non le prix : elle reste vraie après le passage au tarif Standard.
    founder: subscription.metadata.plan === "founder",
    plan: subscription.metadata.plan,
  };
}

export async function kybStatusOf(uid: string): Promise<unknown> {
  return (await firestore().collection("kyb").doc(uid).get()).get("kybStatus");
}

const foundersRef = () => firestore().collection("billing").doc("founders");

/** Réserve une place Fondateur ; false si les 50 sont prises. */
export async function takeFounderPlace(uid: string, nowMs: number): Promise<boolean> {
  return firestore().runTransaction(async (tx) => {
    const holders = (await tx.get(foundersRef())).get("holders") ?? {};
    const next = reserveFounder(holders, uid, nowMs);
    if (next == null) return false;
    tx.set(foundersRef(), { holders: next });
    return true;
  });
}

export async function confirmFounderPlace(uid: string): Promise<void> {
  await foundersRef().set({ holders: { [uid]: 0 } }, { merge: true });
}

export async function cancelStripeSubscriptions(uid: string): Promise<void> {
  const stripe = stripeClient();
  await cancelSubscriptionsOf(uid, {
    findCustomerId,
    list: (customerId) => subscriptionsOf(stripe, customerId),
    cancel: (id) => stripe.subscriptions.cancel(id),
  });
}
