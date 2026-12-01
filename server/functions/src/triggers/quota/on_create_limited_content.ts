import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { exceedsQuota } from "../../quota/quota";

/**
 * events/{eventId} ou promotions/{promoId} créé → si la fiche n'est ni Premium ni partenaire et qu'il est le 4e (ou plus) de la fiche,
 * il est supprimé : les règles Firestore ne savent pas compter, l'app ne fait qu'avertir (`kFreeQuota`, formulaire de création).
 * Une fiche partenaire (`partner == true`, posé par un administrateur du back-office : un pro ne peut pas l'écrire) n'est pas limitée.
 * Le rang se lit sur `createTime` (serveur), jamais sur `createdAt` que le client peut choisir. Les documents du seed sont ignorés.
 * Un compte qui perd son Premium garde ses documents : seule une nouvelle création est jugée. Rejouable sans effet (retry activé
 * à l'export) : un document déjà supprimé n'est plus jugé.
 * Limite connue : un abonnement acheté à l'instant dont le webhook n'a pas encore marqué la fiche `premium` (moins de 3 s mesurées)
 * ferait supprimer une 4e création faite dans cette fenêtre.
 */
export default async (snap: firestore.DocumentSnapshot, context: LegacyEventContext) => {
  const data = snap.data();
  const establishmentId = data?.establishmentId;
  if (data == null || data.seed === true || typeof establishmentId !== "string") return;
  const collection = snap.ref.parent.id;
  try {
    const db = firestore();
    const establishment = (await db.collection("establishments").doc(establishmentId).get()).data();
    if (establishment?.premium === true || establishment?.partner === true) return;
    const siblings = await db.collection(collection).where("establishmentId", "==", establishmentId).get();
    const items = siblings.docs.map((doc) => ({ id: doc.id, createTimeMs: doc.createTime.toMillis() }));
    if (!exceedsQuota(items, snap.id)) return;
    await snap.ref.delete();
    logger.warn(`[quota] ${collection}/${snap.id} supprimé : fiche ${establishmentId} non Premium au-delà de la limite gratuite`);
  } catch (e) {
    logger.error("[Error] onCreateLimitedContent: ", e);
    throw e;
  }
};
