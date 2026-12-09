import { HttpsError } from "../runtime/firebase";

/**
 * Suppressions du back-office (administrateurs seulement : le garde est dans `ownerCallableAdapter`).
 * Les flux ne touchent ni Firestore ni Auth directement : ils parlent à des dépendances injectées, pour être testés sans réseau.
 */

/** Identifiant utilisable tel quel dans `doc()` : un « / » changerait de chemin. */
export const isDocId = (id: unknown): id is string => typeof id === "string" && id.length > 0 && id.length <= 128 && !id.includes("/");

export interface AccountDeps {
  /** Compte Auth ; null s'il n'existe pas (ou plus). */
  readAuthUser(uid: string): Promise<{ email: string | null; isAdmin: boolean } | null>;
  userDocExists(uid: string): Promise<boolean>;
  /** Trace de suppression (`deleted_users`), comme la suppression faite par le titulaire. */
  recordDeleted(uid: string, email: string | null): Promise<void>;
  deleteAuthUser(uid: string): Promise<void>;
  /** `users/{uid}` et tout dessous. Son effacement déclenche la résiliation Stripe et libère le pseudo (déclencheurs serveur). */
  deleteUserDocs(uid: string): Promise<void>;
  deleteKyb(uid: string): Promise<void>;
  deleteFiles(prefix: string): Promise<void>;
  ownedEstablishments(uid: string): Promise<string[]>;
  deleteEstablishment(id: string): Promise<void>;
  /** Fiche gardée mais sans propriétaire (ni Premium, ni badge Fondateur). */
  releaseEstablishment(id: string): Promise<void>;
  /** Libère la place Fondateur éventuellement tenue par ce compte. */
  freeFounderPlace(uid: string): Promise<void>;
}

export interface AccountResult {
  uid: string;
  authDeleted: boolean;
  establishmentsDeleted: number;
  establishmentsReleased: number;
}

export async function deleteAccountFlow(data: unknown, adminUid: string, deps: AccountDeps): Promise<AccountResult> {
  const d = (typeof data === "object" && data !== null ? data : {}) as { uid?: unknown; deleteEstablishments?: unknown };
  if (!isDocId(d.uid)) throw new HttpsError("invalid-argument", "Compte inconnu.");
  const uid = d.uid;
  const withEstablishments = d.deleteEstablishments === true; // strictement : par défaut, les fiches sont gardées
  if (uid === adminUid) throw new HttpsError("failed-precondition", "Vous ne pouvez pas supprimer votre propre compte.");

  const authUser = await deps.readAuthUser(uid);
  if (authUser?.isAdmin) throw new HttpsError("failed-precondition", "Ce compte est administrateur : retirez d'abord son droit d'accès.");
  if (authUser == null && !(await deps.userDocExists(uid))) throw new HttpsError("not-found", "Ce compte n'existe plus.");

  // Le compte Auth d'abord : plus aucune connexion possible pendant que le reste s'efface.
  if (authUser != null) {
    await deps.recordDeleted(uid, authUser.email);
    await deps.deleteAuthUser(uid);
  }

  let deleted = 0;
  let released = 0;
  for (const id of await deps.ownedEstablishments(uid)) {
    if (withEstablishments) {
      await deps.deleteEstablishment(id);
      deleted++;
    } else {
      await deps.releaseEstablishment(id);
      released++;
    }
  }

  await deps.deleteUserDocs(uid);
  await deps.deleteKyb(uid);
  await deps.freeFounderPlace(uid);
  await deps.deleteFiles(`users/${uid}/`);
  await deps.deleteFiles(`kyb/${uid}/`);
  return { uid, authDeleted: authUser != null, establishmentsDeleted: deleted, establishmentsReleased: released };
}

export interface EstablishmentDeps {
  exists(id: string): Promise<boolean>;
  /** Fiche et tout dessous (avis, statistiques, carte des vins). */
  deleteDocs(id: string): Promise<void>;
  /** Évènements et promotions de la fiche (`establishmentId == id`) : orphelins, ils resteraient visibles dans l'app. */
  deleteLinked(id: string): Promise<{ events: number; promotions: number }>;
  deleteFiles(prefix: string): Promise<void>;
}

export async function deleteEstablishmentFlow(data: unknown, deps: EstablishmentDeps): Promise<{ id: string; events: number; promotions: number }> {
  const id = (data as { id?: unknown } | null)?.id;
  if (!isDocId(id)) throw new HttpsError("invalid-argument", "Établissement inconnu.");
  if (!(await deps.exists(id))) throw new HttpsError("not-found", "Cette fiche n'existe plus.");
  const linked = await deps.deleteLinked(id);
  await deps.deleteDocs(id);
  for (const folder of ["establishments", "events", "promotions", "wines"]) await deps.deleteFiles(`${folder}/${id}/`);
  return { id, ...linked };
}
