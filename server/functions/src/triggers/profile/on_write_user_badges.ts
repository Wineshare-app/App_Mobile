import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, logger } from "../../runtime/firebase";
import { badgeXpOf, sameBadgeXp } from "../../profile/badge_xp";
import { propagateAuthor } from "./propagate_author";
import { grantUserRewards } from "./grant_user_rewards";

type UserChange = LegacyDocumentChange<firestore.DocumentSnapshot>;

/**
 * users/{userId} écrit → `userData.badgeXp` recalculé depuis les compteurs (spec profil v2 §3.3). Sortie sans
 * écriture si rien n'a changé : sa propre écriture le redéclenche et s'arrête là (pas de boucle).
 * Déclenché à chaque écriture du doc (présence du skeleton via `setOnline`, compteurs écrits par les autres : follow,
 * amitié), sans lecture ni écriture si rien n'a changé.
 */
async function updateBadgeXp(change: UserChange) {
  if (!change.after.exists) return;
  const userData = change.after.get("userData");
  const xp = badgeXpOf(userData);
  if (sameBadgeXp(userData?.badgeXp, xp)) return;
  try {
    await change.after.ref.update({ "userData.badgeXp": xp });
  } catch (e) {
    logger.error("[Error] onWriteUserBadges: ", e);
    throw e;
  }
}

/** Trois traitements indépendants sur la même invocation : l'échec de l'un n'empêche pas les autres. */
export default async (change: UserChange) => {
  let failure: unknown;
  await Promise.all([updateBadgeXp, propagateAuthor, grantUserRewards].map((run) => run(change).catch((e) => { failure = e; })));
  if (failure !== undefined) throw failure;
};
