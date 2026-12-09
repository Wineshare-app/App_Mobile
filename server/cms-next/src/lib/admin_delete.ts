import { getApp } from "firebase/app";
import { getFunctions, httpsCallable } from "firebase/functions";
import { firebaseApp } from "@/lib/firebase/client";

/** Les fonctions du projet sont déployées en europe-west9 : sans la région, l'appel part vers us-central1 et échoue. */
const call = <In, Out>(name: string) => httpsCallable<In, Out>(getFunctions(getApp(firebaseApp().name), "europe-west9"), name);

export interface AccountDeletion { uid: string; authDeleted: boolean; establishmentsDeleted: number; establishmentsReleased: number }

/** Supprime le compte (connexion, profil, dossier KYB, fichiers). `deleteEstablishments` : supprime aussi ses fiches, sinon elles restent sans propriétaire. */
export const deleteAccount = async (uid: string, deleteEstablishments: boolean): Promise<AccountDeletion> =>
  (await call<{ uid: string; deleteEstablishments: boolean }, AccountDeletion>("adminDeleteAccount")({ uid, deleteEstablishments })).data;

/** Supprime la fiche, ses évènements, ses promotions et ses fichiers. Le compte du propriétaire n'est pas touché. */
export const deleteEstablishment = async (id: string) =>
  (await call<{ id: string }, { id: string; events: number; promotions: number }>("adminDeleteEstablishment")({ id })).data;

/** Message lisible pour une erreur d'appelable (refus, fonction non déployée, réseau). */
export function deletionErrorMessage(e: unknown): string {
  const code = (e as { code?: string } | null)?.code ?? "";
  if (code.endsWith("permission-denied")) return "Réservé aux administrateurs.";
  if (code.endsWith("failed-precondition") || code.endsWith("not-found")) return (e as { message?: string }).message || "Suppression impossible.";
  if (code.endsWith("internal") || code.endsWith("unavailable")) return "La fonction de suppression n'est pas disponible. Réessayez plus tard.";
  return "La suppression a échoué. Réessayez.";
}
