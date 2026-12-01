import { auth as adminAuth } from "firebase-admin";
import { type CallableRequest, HttpsError, logger } from "./firebase";
import { callableAdapter } from "./v2";

type Auth = NonNullable<CallableRequest["auth"]>;
type Owns<TData> = (data: TData | null, auth: Auth) => boolean | Promise<boolean>;

/** Le `uid` de la charge utile est celui du jeton : on n'agit que sur son propre compte. */
export const ownsUid = (data: { uid?: unknown } | null, auth: Auth): boolean => typeof data?.uid === "string" && data.uid === auth.uid;

/** Réservé aux administrateurs : le claim `admin` du jeton doit être le booléen `true` (comme `isAdmin()` des règles), pas une chaîne. */
export const isAdminCaller = (_data: unknown, auth: Auth): boolean => auth.token?.admin === true;

/** Callable fermé à tous (même connecté) : l'appelant n'a aucun droit. */
export const denyAll = (): boolean => false;

/**
 * Le compte qui porte `data.email` est celui du jeton. Résolu côté serveur et comparé par uid : le claim `email` du jeton
 * peut être périmé (jusqu'à 1 h après un changement d'adresse) et désigner l'adresse reprise depuis par un autre compte.
 */
export const ownsEmail =
  (uidOf: (email: string) => Promise<string | undefined>) =>
  async (data: { email?: unknown } | null, auth: Auth): Promise<boolean> =>
    typeof data?.email === "string" && (await uidOf(data.email)) === auth.uid;

/** Adresse sans compte = même refus qu'une adresse d'autrui (pas de fuite sur l'existence d'un compte). */
export const ownsEmailAccount = ownsEmail((email) => adminAuth().getUserByEmail(email).then((u) => u.uid, () => undefined));

/**
 * Callable réservé au titulaire du compte visé. Les handlers du skeleton lisent l'identité dans la charge utile
 * (`uid`, `email`) sans jamais regarder `request.auth` : sans ce garde, n'importe quel appelant agit sur n'importe quel compte.
 * Le refus part avant le chargement du handler. Il est journalisé (tentative sur le compte d'autrui, sonde d'un callable fermé) :
 * module et uid de l'appelant seulement, jamais la charge utile — elle désigne la cible (uid, e-mail) et vient d'un tiers.
 */
export function ownerCallableAdapter<TData = any, TResult = any>(modulePath: string, owns: Owns<TData>, refusal = "Cette action ne concerne que le titulaire du compte.") {
  const run = callableAdapter<TData, TResult>(modulePath);
  return async (request: CallableRequest<TData>): Promise<TResult> => {
    if (request.auth == null) {
      logger.warn(`[garde] ${modulePath} refusé : appelant non connecté`);
      throw new HttpsError("unauthenticated", "Connexion requise.");
    }
    if (!(await owns(request.data ?? null, request.auth))) {
      logger.warn(`[garde] ${modulePath} refusé : droit insuffisant`, { uid: request.auth.uid });
      throw new HttpsError("permission-denied", refusal);
    }
    return run(request);
  };
}
