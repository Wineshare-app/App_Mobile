import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, logger } from "../../runtime/firebase";
import { awardReward } from "../../rewards/award_reward";
import { milestoneRewards, newReferredByCode, referralRewardOf } from "../../rewards/rewards";
import { isValidTargetId } from "../../stats/stats_keys";

/**
 * users/{uid} écrit → jalons franchis (10 établissements, 25 vins) et premier code de parrainage posé :
 * points VIP crédités, une seule fois chacun (ids déterministes) ; le parrainage est plafonné par parrain (`REWARDS.referral.max`,
 * dans `awardReward`). Aucune lecture tant qu'aucun seuil n'est franchi.
 * Appelé par onWriteUserBadges pour ne pas doubler les invocations sur users/{uid} ; sa propre écriture
 * (`vipPoints`) le redéclenche sans rien franchir de nouveau : pas de boucle.
 * Le jalon se joue au franchissement du seuil, à la montée du compteur.
 */
export async function grantUserRewards(change: LegacyDocumentChange<firestore.DocumentSnapshot>): Promise<void> {
  if (!change.after.exists) return;
  const before = change.before.data()?.userData;
  const after = change.after.data()?.userData;
  const uid = change.after.id;
  const milestones = milestoneRewards(before, after);
  const code = newReferredByCode(before, after);
  if (milestones.length === 0 && code == null) return;
  try {
    for (const reward of milestones) await awardReward(uid, reward);
    if (code != null) {
      // Le code a été réservé par son propriétaire dans referral_codes/{code}. S'auto-parrainer ne rapporte rien.
      const owner: unknown = (await firestore().collection("referral_codes").doc(code).get()).get("uid");
      if (isValidTargetId(owner) && owner !== uid) await awardReward(owner, referralRewardOf(uid));
    }
  } catch (e) {
    logger.error("[Error] onWriteUserBadges (récompenses): ", e);
    throw e;
  }
}
