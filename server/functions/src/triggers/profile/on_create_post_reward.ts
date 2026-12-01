import { firestore } from "firebase-admin";
import { logger } from "../../runtime/firebase";
import { awardReward } from "../../rewards/award_reward";
import { tastingRewardOf } from "../../rewards/rewards";

/**
 * posts/{postId} créé → +10 points VIP à l'auteur pour une dégustation publiée (maquette p-057), un seul crédit par
 * post (id `tasting-{postId}` : la transaction le lit, donc idempotent).
 * Plafonné par jour et par compte (`REWARDS.tasting.maxPerDay`, dans `awardReward`). Crédit en une tentative ; la publication n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot) => {
  const grant = tastingRewardOf(snap.id, snap.data());
  if (grant == null) return;
  try {
    await awardReward(grant.authorId, grant.reward);
  } catch (e) {
    logger.error("[Error] onCreatePostReward: ", e);
    throw e;
  }
};
