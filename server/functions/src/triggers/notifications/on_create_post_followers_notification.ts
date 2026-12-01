import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { NEW_POST_MAX_RECIPIENTS, newPostNotif } from "../../notifications/notifications";
import { loadActor, notifyMany } from "../../notifications/store";
import { parisDay } from "../../rewards/rewards";
import { isValidTargetId } from "../../stats/stats_keys";

/**
 * posts/{postId} créé → « a publié une nouvelle dégustation » dans la liste (et en push) des ABONNÉS de l'auteur
 * (`users/{auteur}/followers`), pas de tout le monde : le fil est global, une diffusion générale serait du spam. Au plus UNE
 * entrée par abonné, par auteur et par jour de Paris (id `new_post-{auteur}-{jour}`) : seule la première publication du jour
 * notifie ; au plus {@link NEW_POST_MAX_RECIPIENTS} abonnés par publication. Le nom et la photo viennent de `users/{authorId}`
 * (le client écrit librement `author`). Les posts du seed et ceux qui ne sont pas publiés sont ignorés. Indépendant de
 * `onCreatePostNotification` (propriétaire de la fiche), `onCreatePostVisit` et `onCreatePostReward`, qui écoutent le même document.
 * Abonnés pris dans l'ordre des identifiants. Notification envoyée en une tentative ; la publication n'en dépend pas.
 */
export default async (snap: firestore.QueryDocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  if (data.seed === true || data.status !== "published" || !isValidTargetId(data.authorId)) return;
  const { postId } = context.params;
  try {
    const actor = await loadActor(data.authorId);
    if (actor == null) return logger.warn(`onCreatePostFollowersNotification : compte ${data.authorId} introuvable, aucune notification`);
    // Une place de plus que la borne : l'auteur, s'il figure parmi ses abonnés, est écarté sans entamer les {NEW_POST_MAX_RECIPIENTS} destinataires.
    const followers = await firestore().collection("users").doc(data.authorId).collection("followers").limit(NEW_POST_MAX_RECIPIENTS + 1).get();
    const to = followers.docs.map((d) => d.id).filter((uid) => uid !== data.authorId).slice(0, NEW_POST_MAX_RECIPIENTS);
    if (to.length === 0) return;
    await notifyMany(to, newPostNotif({ postId, actor, day: parisDay(new Date()) }));
  } catch (e) {
    logger.error("[Error] onCreatePostFollowersNotification: ", e);
    throw e;
  }
};
