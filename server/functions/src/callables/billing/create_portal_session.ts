import { type CallableRequest, HttpsError } from "../../runtime/firebase";
import { findCustomerId, siteUrl, stripeClient } from "../../billing/gateway";

/** Ouvre l'espace client Stripe (carte, factures, résiliation) du compte appelant. */
export default async (_data: unknown, request: CallableRequest) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Connectez-vous pour gérer votre abonnement.");
  const customer = await findCustomerId(uid);
  if (customer == null) throw new HttpsError("failed-precondition", "Vous n'avez pas encore d'abonnement.");
  const session = await stripeClient().billingPortal.sessions.create({ customer, return_url: `${siteUrl()}/abonnement` });
  return { url: session.url };
};
