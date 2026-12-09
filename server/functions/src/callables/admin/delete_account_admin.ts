import { auth, firestore, storage } from "firebase-admin";
import { type CallableRequest, logger } from "../../runtime/firebase";
import { type AccountDeps, deleteAccountFlow } from "../../admin_delete/admin_delete";
import { deleteEstablishmentDocs } from "./delete_establishment_admin";
import { DeletedUserRepositoryRepository } from "../../database/deleted_users/deleted_user_repository";
import { DeletedUserModel } from "../../model/deleted_user/deleted_user_model";

/**
 * Back-office : supprime le compte d'un utilisateur ou d'un professionnel (administrateurs seulement : garde dans `ownerCallableAdapter`).
 * Données { uid, deleteEstablishments? } ; réponse { uid, authDeleted, establishmentsDeleted, establishmentsReleased }.
 * Jamais journalisés : l'e-mail. Uid seulement.
 */
export default async (data: unknown, request: CallableRequest<unknown>) => {
  const db = firestore();
  const deps: AccountDeps = {
    readAuthUser: async (uid) => {
      try {
        const u = await auth().getUser(uid);
        return { email: u.email ?? null, isAdmin: u.customClaims?.admin === true };
      } catch (e) {
        if ((e as { code?: string })?.code === "auth/user-not-found") return null;
        throw e;
      }
    },
    userDocExists: async (uid) => (await db.doc(`users/${uid}`).get()).exists,
    recordDeleted: async (uid, email) => {
      const trace = new DeletedUserModel();
      trace.uid = uid;
      trace.email = email ?? undefined;
      trace.deletedAt = firestore.Timestamp.now();
      await DeletedUserRepositoryRepository.instance.add({ ...trace });
    },
    deleteAuthUser: (uid) => auth().deleteUser(uid),
    deleteUserDocs: (uid) => db.recursiveDelete(db.doc(`users/${uid}`)),
    deleteKyb: async (uid) => void (await db.doc(`kyb/${uid}`).delete()),
    deleteFiles: async (prefix) => void (await storage().bucket().deleteFiles({ prefix })),
    ownedEstablishments: async (uid) => (await db.collection("establishments").where("ownerUid", "==", uid).get()).docs.map((d) => d.id),
    deleteEstablishment: async (id) => void (await deleteEstablishmentDocs(id)),
    releaseEstablishment: async (id) => {
      await db.doc(`establishments/${id}`).update({ ownerUid: null, premium: false, premiumUntil: null, founder: firestore.FieldValue.delete() });
    },
    freeFounderPlace: async (uid) => {
      await db.doc("billing/founders").set({ holders: { [uid]: firestore.FieldValue.delete() } }, { merge: true });
    },
  };
  const result = await deleteAccountFlow(data, request.auth!.uid, deps);
  logger.info("adminDeleteAccount", { by: request.auth!.uid, ...result });
  return result;
};
