import { firestore } from "firebase-admin";
import { isValidTargetId } from "../../stats/stats_keys";
import { UserProvider } from "../../provider/user_provider";
import { InternalNotificationRepository } from "../../database/user/notification/notification_repository";
import { HttpsError, type LegacyEventContext, logger } from "../../runtime/firebase";

export default async (snapshot: firestore.DocumentSnapshot<firestore.DocumentData>, context: LegacyEventContext): Promise<void> => {
  try {
    const userId: string = context.params.userId;
    // Document `metadata/stripe` VIDE créé à l'inscription par le paquet Kosmos skeleton (non modifiable) : supprimé avec le compte, sans dépôt Stripe.
    await snapshot.ref.collection("metadata").doc("stripe").delete();
    await UserProvider.instance.metadataRepository.deleteDocument(userId);
    await UserProvider.instance.securityRepository.deleteDocument(userId);
    // Libère le pseudo réservé (pseudos/{pseudoLower}), seulement s'il appartient bien à ce compte.
    const pseudoLower = snapshot.get("pseudoLower");
    if (typeof pseudoLower === "string" && isValidTargetId(pseudoLower)) {
      const reservation = firestore().collection("pseudos").doc(pseudoLower);
      if ((await reservation.get()).get("uid") === userId) await reservation.delete();
    }
    await InternalNotificationRepository.instance.deleteCollectionFromParent(snapshot.ref);
  } catch (e: any) {
    logger.error("[Error] onDeleteUser: ", e);
    throw new HttpsError("internal", e.message);
  }
};
