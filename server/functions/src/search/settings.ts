/**
 * Recherche Algolia — réglages et synonymes des index, en données pures (spec Algolia, §« Réglages »). Appliqués par le
 * script `tool/algolia/reindex.mjs` ; rien ne les écrit à la volée. Testés par `settings.test.ts`, qui vérifie que
 * chaque attribut réglé est un champ que `records.ts` produit.
 */
import { type SearchKind } from "./records";

/** Langues réglées (sous-ensemble des langues d'Algolia). */
type Language = "fr" | "en";

export interface SearchSettings {
  /** Par ordre d'importance. */
  searchableAttributes: string[];
  attributesForFaceting: string[];
  customRanking: string[];
  queryLanguages: Language[];
  ignorePlurals: boolean;
  removeStopWords: Language[];
  typoTolerance: boolean;
}

/** « Regular synonyms » d'Algolia : tous les termes du groupe sont équivalents. */
export interface SearchSynonym {
  objectID: string;
  type: "synonym";
  synonyms: string[];
}

const ATTRIBUTES: Record<SearchKind, Pick<SearchSettings, "searchableAttributes" | "attributesForFaceting" | "customRanking">> = {
  establishments: {
    searchableAttributes: ["name", "type", "city", "tags", "region", "postalCode", "department", "country", "address", "description"],
    attributesForFaceting: ["filterOnly(type)", "filterOnly(partner)", "filterOnly(premium)"],
    customRanking: ["desc(premium)", "desc(rating)"],
  },
  wines: { searchableAttributes: ["name", "appellation", "region", "country", "color"], attributesForFaceting: [], customRanking: [] },
  users: { searchableAttributes: ["firstname", "lastname", "pseudo"], attributesForFaceting: [], customRanking: [] },
};

/** Réglages de l'index d'un type (copie : l'appelant peut la modifier sans toucher aux suivantes). */
export function settingsFor(kind: SearchKind): SearchSettings {
  const a = ATTRIBUTES[kind];
  return {
    searchableAttributes: [...a.searchableAttributes],
    attributesForFaceting: [...a.attributesForFaceting],
    customRanking: [...a.customRanking],
    queryLanguages: ["fr", "en"],
    ignorePlurals: true,
    removeStopWords: ["fr"],
    typoTolerance: true,
  };
}

const WINE_SYNONYMS: ReadonlyArray<readonly [string, readonly string[]]> = [
  ["rouge-red", ["rouge", "red"]],
  ["blanc-white", ["blanc", "white"]],
  ["bulles", ["bulles", "champagne", "crémant", "mousseux", "pétillant"]],
  ["cave-caviste", ["cave", "caviste"]],
  ["bio-biologique", ["bio", "biologique"]],
  ["nature-naturel", ["nature", "naturel"]],
  ["bar-a-vin", ["bar à vin", "bar a vin"]],
];

/** Synonymes du vin pour les fiches et les vins ; aucun pour les comptes (chercher une personne ne passe pas par eux). */
export function synonymsFor(kind: SearchKind): SearchSynonym[] {
  if (kind === "users") return [];
  return WINE_SYNONYMS.map(([id, synonyms]) => ({ objectID: `syn-${id}`, type: "synonym", synonyms: [...synonyms] }));
}
