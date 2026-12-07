import { type firestore } from "firebase-admin";
import { type LegacyEventContext } from "../../runtime/firebase";
import { cancelStripeSubscriptions } from "../../billing/gateway";

/** users/{uid} supprimé → résiliation Stripe. L'erreur remonte : la fonction est rejouée tant que Stripe n'a pas répondu. */
export default async (_snapshot: firestore.DocumentSnapshot, context: LegacyEventContext): Promise<void> => {
  await cancelStripeSubscriptions(context.params.userId);
};
