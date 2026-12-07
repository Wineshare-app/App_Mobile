import { test } from "node:test";
import * as assert from "node:assert";
import { cancelSubscriptionsOf } from "./cancel";

const deps = (customerId: string | null, statuses: string[], cancelled: string[]) => ({
  findCustomerId: async () => customerId,
  list: async () => statuses.map((status, i) => ({ id: `sub_${i}`, status })),
  cancel: async (id: string) => cancelled.push(id),
});

test("compte supprimé : seuls les abonnements encore vivants sont résiliés", async () => {
  const cancelled: string[] = [];
  await cancelSubscriptionsOf("u", deps("cus_1", ["active", "canceled", "trialing", "incomplete_expired", "past_due"], cancelled));
  assert.deepStrictEqual(cancelled, ["sub_0", "sub_2", "sub_4"]);
});

test("compte sans client Stripe : rien à résilier", async () => {
  const cancelled: string[] = [];
  await cancelSubscriptionsOf("u", deps(null, ["active"], cancelled));
  assert.deepStrictEqual(cancelled, []);
});
