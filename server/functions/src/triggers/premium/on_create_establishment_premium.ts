import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { inheritSubscription } from "../../premium/store";

/**
 * establishments/{id} créé → si son propriétaire (`ownerUid`) est déjà Premium (abonnement acheté avant la création de la fiche),
 * la fiche l'est aussi dès sa création. Le webhook RevenueCat ne recopie l'abonnement que sur les fiches qui existent à l'évènement.
 * Sans abonnement actif, rien n'est écrit. Rejouable sans effet : une fiche déjà Premium n'est pas réécrite.
 */
export default async (snap: firestore.DocumentSnapshot, context: LegacyEventContext) => {
  const uid = snap.data()?.ownerUid;
  if (typeof uid !== "string" || uid === "") return;
  try {
    if (await inheritSubscription(snap.ref, uid, Date.now())) logger.info(`[premium] fiche ${snap.id} Premium dès sa création (abonnement de son propriétaire)`);
  } catch (e) {
    logger.error("[Error] onCreateEstablishmentPremium: ", e);
    throw e;
  }
};
