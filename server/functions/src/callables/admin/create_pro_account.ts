import { auth, firestore } from "firebase-admin";
import { type CallableRequest, HttpsError, logger } from "../../runtime/firebase";
import { buildProAccountDocs, createProAccountFlow, type ProAccountDeps } from "../../pro_account/pro_account";

/**
 * Crée le compte d'un professionnel pour une fiche sans propriétaire, ou renouvelle son mot de passe tant qu'il ne s'est jamais
 * connecté (back-office, administrateurs seulement : le garde est dans `ownerCallableAdapter`). Aucun e-mail n'est envoyé :
 * l'administrateur transmet lui-même les identifiants.
 * Données { email, establishmentId } ou { establishmentId, reset: true } ; réponse { uid, email, password } (affichée une seule fois).
 * Jamais journalisés : l'e-mail et le mot de passe, ni l'objet résultat. Uid et id de fiche seulement.
 */
export default async (data: unknown, request: CallableRequest<unknown>) => {
  if (request.auth == null) throw new HttpsError("unauthenticated", "Connexion requise.");
  const db = firestore();
  const deps: ProAccountDeps = {
    readEstablishment: async (id) => {
      const snap = await db.doc(`establishments/${id}`).get();
      return snap.exists ? { name: String(snap.get("name") ?? ""), ownerUid: snap.get("ownerUid") ?? null } : null;
    },
    createAuthUser: async (email, password) => {
      try {
        return (await auth().createUser({ email, password, emailVerified: false })).uid;
      } catch (e) {
        // Le flux remplace l'erreur par un message neutre : sans ce journal, un refus d'Auth (politique de mot de passe…) reste invisible. Code seul ; « e-mail déjà pris » est un refus attendu.
        const code = (e as { code?: string })?.code;
        if (code !== "auth/email-already-exists") logger.error("[Error] createProAccount : création du compte Auth refusée", { code });
        throw e;
      }
    },
    deleteAuthUser: async (uid) => {
      try {
        await auth().deleteUser(uid);
      } catch (e) {
        logger.error("[Error] createProAccount : compensation impossible, compte Auth orphelin", { uid, code: (e as { code?: string })?.code });
        throw e;
      }
    },
    attach: async (uid, email, establishmentId, establishmentName) => {
      const docs = buildProAccountDocs({ uid, email, establishmentId, establishmentName, adminUid: request.auth!.uid, now: firestore.FieldValue.serverTimestamp() });
      const estRef = db.doc(`establishments/${establishmentId}`);
      await db.runTransaction(async (tx) => {
        const est = await tx.get(estRef);
        if (!est.exists) throw Object.assign(new Error("not-found"), { code: "not-found" });
        const owner = est.get("ownerUid");
        if (typeof owner === "string" && owner !== "") throw Object.assign(new Error("owned"), { code: "failed-precondition" });
        tx.create(db.doc(`users/${uid}`), docs.user);
        tx.create(db.doc(`users/${uid}/metadata/security`), docs.security);
        tx.create(db.doc(`users/${uid}/metadata/metadata`), docs.metadata);
        tx.create(db.doc(`users/${uid}/metadata/notifications`), docs.notifications);
        tx.create(db.doc(`kyb/${uid}`), docs.kyb); // création stricte : jamais d'écrasement d'un dossier
        tx.update(estRef, docs.establishment);
      });
    },
    readAccount: async (uid) => {
      try {
        const u = await auth().getUser(uid);
        return { email: u.email ?? null, neverSignedIn: !u.metadata.lastSignInTime };
      } catch (e) {
        if ((e as { code?: string })?.code === "auth/user-not-found") return null;
        throw e;
      }
    },
    setPassword: async (uid, password) => {
      try {
        await auth().updateUser(uid, { password });
      } catch (e) {
        logger.error("[Error] createProAccount : changement de mot de passe refusé", { uid, code: (e as { code?: string })?.code });
        throw e;
      }
    },
  };
  const result = await createProAccountFlow(deps, data, request.auth.uid);
  const reset = (data as { reset?: unknown } | null)?.reset === true;
  logger.info(`[Info] createProAccount : ${reset ? "mot de passe renouvelé" : "compte créé"}`, { uid: result.uid, establishmentId: (data as { establishmentId?: string }).establishmentId });
  return result;
};
