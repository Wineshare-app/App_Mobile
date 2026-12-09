import { firestore, storage } from "firebase-admin";
import { type CallableRequest, logger } from "../../runtime/firebase";
import { deleteEstablishmentFlow, type EstablishmentDeps } from "../../admin_delete/admin_delete";

const db = () => firestore();

export const establishmentDeps = (): EstablishmentDeps => ({
  exists: async (id) => (await db().doc(`establishments/${id}`).get()).exists,
  deleteDocs: (id) => db().recursiveDelete(db().doc(`establishments/${id}`)),
  deleteLinked: async (id) => {
    // Un par un : chaque suppression d'évènement déclenche ses propres notifications d'annulation côté serveur.
    const events = await db().collection("events").where("establishmentId", "==", id).get();
    for (const e of events.docs) await db().recursiveDelete(e.ref);
    const promotions = await db().collection("promotions").where("establishmentId", "==", id).get();
    for (const p of promotions.docs) await db().recursiveDelete(p.ref);
    return { events: events.size, promotions: promotions.size };
  },
  deleteFiles: async (prefix) => void (await storage().bucket().deleteFiles({ prefix })),
});

/** Fiche, ses évènements, ses promotions et ses fichiers. */
export const deleteEstablishmentDocs = async (id: string) => deleteEstablishmentFlow({ id }, establishmentDeps());

/**
 * Back-office : supprime un établissement (administrateurs seulement : garde dans `ownerCallableAdapter`). Le compte du propriétaire n'est
 * pas touché. Données { id } ; réponse { id, events, promotions }.
 */
export default async (data: unknown, request: CallableRequest<unknown>) => {
  const result = await deleteEstablishmentFlow(data, establishmentDeps());
  logger.info("adminDeleteEstablishment", { by: request.auth!.uid, ...result });
  return result;
};
