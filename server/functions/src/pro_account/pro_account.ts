import { randomBytes } from "node:crypto";
import { HttpsError } from "../runtime/firebase";

/** Ce que le flux a besoin du monde extérieur : tout passe par là pour être testable sans Firebase. */
export interface ProAccountDeps {
  readEstablishment(id: string): Promise<{ name: string; ownerUid?: string | null } | null>;
  /** Crée le compte Auth avec ce mot de passe. Lève `auth/email-already-exists` si l'e-mail est pris. */
  createAuthUser(email: string, password: string): Promise<string>;
  deleteAuthUser(uid: string): Promise<void>;
  /** Écrit tous les documents en une transaction qui revérifie que la fiche n'a pas de propriétaire (lève `failed-precondition` sinon, `not-found` si la fiche a disparu). */
  attach(uid: string, email: string, establishmentId: string, establishmentName: string): Promise<void>;
  /** `null` : aucun compte Auth pour cet uid. `neverSignedIn` : le compte ne s'est jamais connecté. */
  readAccount(uid: string): Promise<{ email: string | null; neverSignedIn: boolean } | null>;
  /** Envoie au professionnel l'e-mail d'accès : son adresse de connexion et un lien pour choisir lui-même son mot de passe. Lève si l'envoi échoue. */
  sendAccessEmail(email: string, establishmentName: string): Promise<void>;
}

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export function normalizeEmail(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const email = value.trim().toLowerCase();
  return email.length <= 254 && EMAIL.test(email) ? email : null;
}

/** Identifiant utilisable tel quel dans `doc()` : un « / » changerait de chemin. */
const isDocId = (id: unknown): id is string => typeof id === "string" && id.length > 0 && id.length <= 128 && !id.includes("/");

/**
 * Mot de passe initial du compte, que personne ne voit jamais : le professionnel choisit le sien par le lien de l'e-mail d'accès.
 * 9 octets aléatoires (12 caractères de [A-Za-z0-9_-]) puis « aA1! » : la politique de mots de passe du projet Firebase exige une
 * minuscule, une majuscule, un chiffre et un caractère spécial ; sans ce suffixe, `createUser` refuse la plupart des tirages
 * (constaté en production). Le suffixe est fixe, l'aléa vient des 12 premiers caractères.
 */
export const generatePassword = (): string => `${randomBytes(9).toString("base64url")}aA1!`;

export function validateInput(data: unknown): { reset: false; email: string; establishmentId: string } | { reset: true; establishmentId: string } {
  const d = (typeof data === "object" && data !== null ? data : {}) as { email?: unknown; establishmentId?: unknown; reset?: unknown };
  const reset = d.reset === true; // strictement : "true" ou 1 ne prennent pas cette branche
  const email = reset ? null : normalizeEmail(d.email);
  if (!reset && email === null) throw new HttpsError("invalid-argument", "E-mail invalide.");
  if (!isDocId(d.establishmentId)) throw new HttpsError("invalid-argument", "Identifiant de fiche invalide.");
  return reset ? { reset: true, establishmentId: d.establishmentId } : { reset: false, email: email!, establishmentId: d.establishmentId };
}

/**
 * Documents d'un compte pro créé par un administrateur : de quoi traverser les gardes de l'app pro (users, metadata/security
 * pour sortir du chargeur, metadata/metadata pour acceptCgu, KYB validé d'office). CGU non acceptées et téléphone vide : le pro
 * les règle lui-même à sa première connexion. Forme du KYB : cms/scripts/kyb-backfill.mjs.
 */
export function buildProAccountDocs(a: { uid: string; email: string; establishmentId: string; establishmentName: string; adminUid: string; now: unknown }) {
  return {
    user: { id: a.uid, email: a.email, phone: null, userType: "pro", cguAccepted: false, cguAcceptedDate: null, profilCompleted: true, createdAt: a.now },
    security: { cguAccepted: false, profilCompleted: true, createdAt: a.now },
    metadata: { createdAt: a.now, cguAccepted: false },
    notifications: {},
    kyb: {
      lastName: "", firstName: "", companyName: a.establishmentName, identityDocPath: null, kbisDocPath: null, license4DocPath: null,
      kybStatus: "APPROVED", rejectionReason: null, submittedAt: null, reviewedAt: a.now, reviewedBy: a.adminUid, migrated: true,
    },
    establishment: { ownerUid: a.uid, updatedAt: a.now },
  };
}

const hasOwner = (e: { ownerUid?: string | null }) => typeof e.ownerUid === "string" && e.ownerUid !== "";
const codeOf = (e: unknown) => (e as { code?: string } | null)?.code;

/** `emailSent` : l'e-mail d'accès est parti. Jamais de mot de passe dans la réponse : le professionnel le choisit lui-même. */
type ProAccessResult = { uid: string; email: string; emailSent: boolean };

export async function createProAccountFlow(deps: ProAccountDeps, data: unknown, adminUid: string): Promise<ProAccessResult> {
  const input = validateInput(data);
  const establishment = await deps.readEstablishment(input.establishmentId);
  if (establishment === null) throw new HttpsError("not-found", "Fiche introuvable.");
  if (input.reset) return resendInvitation(deps, establishment);
  if (hasOwner(establishment)) throw new HttpsError("failed-precondition", "Cette fiche a déjà un propriétaire.");

  const { email, establishmentId } = input;
  const password = generatePassword();
  let uid: string;
  try {
    uid = await deps.createAuthUser(email, password);
  } catch (e) {
    if (codeOf(e) === "auth/email-already-exists") throw new HttpsError("already-exists", "Cet e-mail est déjà utilisé par un compte (application WineShare ou WineShare Pro) : demandez une autre adresse au professionnel.");
    throw new HttpsError("internal", "Le compte n'a pas pu être créé.");
  }

  try {
    await deps.attach(uid, email, establishmentId, establishment.name);
  } catch (e) {
    await deps.deleteAuthUser(uid).catch(() => undefined); // compensation : pas de compte Auth sans documents
    if (codeOf(e) === "failed-precondition") throw new HttpsError("failed-precondition", "Cette fiche a déjà un propriétaire.");
    if (codeOf(e) === "not-found") throw new HttpsError("not-found", "Fiche introuvable.");
    throw new HttpsError("internal", "Le compte n'a pas pu être créé.");
  }
  // Le compte existe : un échec d'envoi ne l'annule pas, l'administrateur peut renvoyer l'invitation.
  const emailSent = await deps.sendAccessEmail(email, establishment.name).then(() => true, () => false);
  return { uid, email, emailSent };
}

/**
 * Renvoi de l'invitation (e-mail d'accès avec un nouveau lien) avant la première connexion. Seul un compte jamais connecté est touché :
 * un compte créé par le professionnel lui-même s'est forcément connecté, l'administrateur n'a donc rien à lui renvoyer.
 */
async function resendInvitation(deps: ProAccountDeps, establishment: { name: string; ownerUid?: string | null }): Promise<ProAccessResult> {
  if (!hasOwner(establishment)) throw new HttpsError("failed-precondition", "Cette fiche n'a pas encore de compte.");
  const uid = establishment.ownerUid as string;
  const account = await deps.readAccount(uid);
  if (account === null) throw new HttpsError("not-found", "Le compte rattaché à cette fiche n'existe plus.");
  if (!account.neverSignedIn) throw new HttpsError("failed-precondition", "Ce professionnel s'est déjà connecté : il peut utiliser « Mot de passe oublié » dans l'application.");
  if (account.email === null) throw new HttpsError("failed-precondition", "Ce compte n'a pas d'adresse e-mail : il se connecte autrement (téléphone, Google ou Apple).");
  try {
    await deps.sendAccessEmail(account.email, establishment.name);
  } catch {
    throw new HttpsError("internal", "L'e-mail n'a pas pu être envoyé. Réessayez.");
  }
  return { uid, email: account.email, emailSent: true };
}
