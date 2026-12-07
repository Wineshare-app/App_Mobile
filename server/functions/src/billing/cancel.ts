/** Compte supprimé : ses abonnements Stripe sont résiliés tout de suite, pour qu'il ne soit plus débité. */

export interface CancelDeps {
  findCustomerId: (uid: string) => Promise<string | null>;
  list: (customerId: string) => Promise<{ id: string; status: string }[]>;
  cancel: (subscriptionId: string) => Promise<unknown>;
}

const ENDED = new Set(["canceled", "incomplete_expired"]);

/** Rejouable sans effet : un abonnement déjà terminé n'est pas résilié une seconde fois. */
export async function cancelSubscriptionsOf(uid: string, { findCustomerId, list, cancel }: CancelDeps): Promise<void> {
  const customerId = await findCustomerId(uid);
  if (customerId == null) return;
  for (const subscription of await list(customerId)) {
    if (!ENDED.has(subscription.status)) await cancel(subscription.id);
  }
}
