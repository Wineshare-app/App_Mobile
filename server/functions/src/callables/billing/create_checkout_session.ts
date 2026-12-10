import { type CallableRequest, HttpsError } from "../../runtime/firebase";
import { checkoutRefusal, isPlan, trialDaysFor } from "../../billing/billing";
import { ensureCustomerId, kybStatusOf, priceOf, siteUrl, stripeClient, subscriptionsOf, takeFounderPlace, taxRate } from "../../billing/gateway";

/** Ouvre la page de paiement Stripe de la formule choisie (données `{ plan }`, réponse `{ url }`). Le compte est celui de l'appelant. */
export default async (data: { plan?: unknown } | null, request: CallableRequest) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Connectez-vous pour vous abonner.");
  const plan = data?.plan;
  if (!isPlan(plan)) throw new HttpsError("invalid-argument", "Formule inconnue.");

  const stripe = stripeClient();
  const customer = await ensureCustomerId(stripe, uid, request.auth?.token.email);
  const statuses: string[] = (await subscriptionsOf(stripe, customer)).map((s) => s.status);
  const nowMs = Date.now();
  const refusal = checkoutRefusal({ plan, kybStatus: await kybStatusOf(uid), statuses, nowMs });
  if (refusal != null) throw new HttpsError("failed-precondition", refusal);

  // Une seule page de paiement ouverte à la fois : deux onglets payés feraient deux abonnements.
  const open = await stripe.checkout.sessions.list({ customer, status: "open" });
  for (const session of open.data) await stripe.checkout.sessions.expire(session.id);

  if (plan === "founder" && !(await takeFounderPlace(uid, nowMs))) {
    throw new HttpsError("resource-exhausted", "Les 30 places Fondateur sont prises.");
  }

  const trial = trialDaysFor(plan, statuses.some((s) => s !== "incomplete_expired"));
  const session = await stripe.checkout.sessions.create({
    mode: "subscription",
    customer,
    client_reference_id: uid,
    line_items: [{ price: priceOf(plan), quantity: 1 }],
    payment_method_collection: "always",
    subscription_data: { metadata: { uid, plan }, default_tax_rates: [taxRate()], ...(trial == null ? {} : { trial_period_days: trial }) },
    billing_address_collection: "required",
    tax_id_collection: { enabled: true },
    customer_update: { address: "auto", name: "auto" },
    locale: "fr",
    expires_at: Math.floor(nowMs / 1000) + 31 * 60,
    success_url: `${siteUrl()}/abonnement?statut=succes`,
    cancel_url: `${siteUrl()}/abonnement?statut=annule`,
  });
  return { url: session.url };
};
