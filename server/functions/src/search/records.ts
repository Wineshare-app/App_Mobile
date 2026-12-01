/**
 * Recherche Algolia — enregistrements des index et décision d'indexation (spec Algolia, §« Ce qui entre dans les index »).
 * Logique pure, sans Firebase ni Algolia, testée par `records.test.ts`. Chaque enregistrement est construit champ par
 * champ depuis une liste blanche, JAMAIS par recopie du document : `users` porte e-mail, téléphone et jetons, les
 * fiches un e-mail et un téléphone de contact, et un index Algolia est lisible par la clé de recherche publique.
 */
import { isDeepStrictEqual } from "node:util";

export type SearchKind = "establishments" | "wines" | "users";

/** Application Algolia de WineShare (identifiant public, pas un secret) : valeur par défaut du paramètre `ALGOLIA_APP_ID`. */
export const ALGOLIA_APP_ID_DEFAULT = "OSJY4SX68Q";

/** Un index par collection ; un seul environnement (pas de suffixe `_dev`). */
export const SEARCH_INDEXES: Record<SearchKind, string> = {
  establishments: "wineshare_establishments",
  wines: "wineshare_wines",
  users: "wineshare_users",
};

/** `objectID` = identifiant du document Firestore (contrat avec le client) ; le reste est du JSON pur. */
export interface SearchRecord {
  objectID: string;
  [field: string]: unknown;
}

export type SearchAction = { kind: "save"; record: SearchRecord } | { kind: "delete"; objectID: string } | { kind: "skip" };

const ID = /^[A-Za-z0-9_-]{1,128}$/;
const MAX_TEXT = 300;
const MAX_DESCRIPTION = 1000;
const MAX_LIST = 100;
const MAX_URL = 2000;

const isId = (v: unknown): v is string => typeof v === "string" && ID.test(v);
const asObject = (v: unknown): Record<string, unknown> | null => (v !== null && typeof v === "object" && !Array.isArray(v) ? (v as Record<string, unknown>) : null);

/** Texte rogné et borné (par caractère entier) ; tout ce qui n'est pas une chaîne (Timestamp, nombre, objet…) vaut "". */
function text(v: unknown, max = MAX_TEXT): string {
  if (typeof v !== "string") return "";
  const t = v.trim();
  return t.length <= max ? t : [...t].slice(0, max).join("").trimEnd();
}

/** Liste de textes non vides, sans doublon, bornée. */
const texts = (v: unknown): string[] => (Array.isArray(v) ? [...new Set(v.map((t) => text(t)).filter((t) => t !== ""))].slice(0, MAX_LIST) : []);

/** Liste d'identifiants de documents valides, sans doublon, bornée. */
const ids = (v: unknown): string[] => (Array.isArray(v) ? [...new Set(v.filter(isId))].slice(0, MAX_LIST) : []);

/**
 * L'URL, si c'est une URL `https://` valide (les photos sont écrites par les clients : ni `http`, ni `javascript:`, ni
 * `data:`), sinon undefined. Même règle que `actorOf` (notifications) ; pas de restriction au bucket Storage.
 */
function httpsUrl(v: unknown): string | undefined {
  if (typeof v !== "string") return undefined;
  const s = v.trim();
  if (s.length > MAX_URL || /\s/.test(s)) return undefined;
  try {
    return new URL(s).protocol === "https:" ? s : undefined;
  } catch {
    return undefined;
  }
}

const within = (v: unknown, max: number): v is number => typeof v === "number" && Number.isFinite(v) && Math.abs(v) <= max;

/**
 * `_geoloc` d'une fiche : `location{lat,lng}` (seed) ou `lat`/`lng` à plat, comme `EstablishmentModel` les lit. Aucune
 * règle n'autorise un client à les écrire. Absent si l'un des deux n'est pas un nombre fini dans les bornes.
 */
function geoloc(d: Record<string, unknown>): { lat: number; lng: number } | undefined {
  const loc = asObject(d.location);
  const lat = loc === null ? d.lat : loc.lat;
  const lng = loc === null ? d.lng : loc.lng;
  return within(lat, 90) && within(lng, 180) ? { lat, lng } : undefined;
}

/** `establishments/{id}` : seulement les fiches `visible === true` ; ni e-mail, ni téléphone, ni propriétaire, ni horaires. */
export function establishmentRecord(id: string, data: unknown): SearchRecord | null {
  const d = asObject(data);
  if (!isId(id) || d === null || d.visible !== true) return null;
  const name = text(d.name);
  if (name === "") return null;
  const geo = geoloc(d);
  return {
    objectID: id,
    name,
    type: text(d.type),
    city: text(d.city),
    region: text(d.region),
    department: text(d.department),
    country: text(d.country),
    postalCode: text(d.postalCode),
    address: text(d.address),
    // Les tags sont réservés à l'abonnement : sans lui l'app ne les affiche pas, la recherche ne doit pas non plus les trouver.
    tags: d.premium === true ? texts(d.tags) : [],
    description: text(d.description, MAX_DESCRIPTION),
    partner: d.partner === true,
    premium: d.premium === true,
    rating: typeof d.rating === "number" && Number.isFinite(d.rating) ? d.rating : 0,
    ...(geo === undefined ? {} : { _geoloc: geo }),
  };
}

/** `wines/{id}` : identité du vin et fiches qui le servent ; ni prix, ni image. */
export function wineRecord(id: string, data: unknown): SearchRecord | null {
  const d = asObject(data);
  if (!isId(id) || d === null) return null;
  const name = text(d.name);
  if (name === "") return null;
  return {
    objectID: id,
    name,
    region: text(d.region),
    country: text(d.country),
    appellation: text(d.appellation),
    color: text(d.color),
    establishmentIds: ids(d.establishmentIds),
  };
}

/**
 * `users/{uid}` : seulement les comptes `userType === "client"`, avec prénom, nom, pseudo et la miniature
 * (`userProfileImage.compressedUrl`, https). RIEN d'autre : ni e-mail, ni téléphone, ni date de naissance, ni compteurs.
 * Un compte sans aucun nom (profil pas encore rempli) n'a rien à chercher.
 */
export function userRecord(id: string, data: unknown): SearchRecord | null {
  const d = asObject(data);
  if (!isId(id) || d === null || d.userType !== "client") return null;
  const firstname = text(d.firstname);
  const lastname = text(d.lastname);
  const pseudo = text(d.pseudo);
  if (firstname === "" && lastname === "" && pseudo === "") return null;
  const image = httpsUrl(asObject(d.userProfileImage)?.compressedUrl);
  return { objectID: id, firstname, lastname, pseudo, ...(image === undefined ? {} : { userProfileImage: image }) };
}

const BUILDERS: Record<SearchKind, (id: string, data: unknown) => SearchRecord | null> = {
  establishments: establishmentRecord,
  wines: wineRecord,
  users: userRecord,
};

/** Enregistrement d'un document (`data()` d'un snapshot, undefined s'il n'existe pas), ou null s'il ne doit pas être indexé. */
export const recordOf = (kind: SearchKind, id: string, data: unknown): SearchRecord | null => BUILDERS[kind](id, data);

/**
 * Que faire d'une écriture, d'après l'enregistrement calculé avant et après ? Suppression ou devenu non indexable :
 * `delete`, seulement si l'ancien état était indexé. Enregistrement identique (comparaison profonde) : `skip`, car
 * `users` reçoit des écritures de compteurs et de présence très fréquentes qui ne changent rien à l'index.
 */
export function searchAction(before: SearchRecord | null, after: SearchRecord | null): SearchAction {
  if (after === null) return before === null ? { kind: "skip" } : { kind: "delete", objectID: before.objectID };
  return before !== null && isDeepStrictEqual(before, after) ? { kind: "skip" } : { kind: "save", record: after };
}
