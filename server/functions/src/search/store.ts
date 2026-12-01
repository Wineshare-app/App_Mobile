import { algoliasearch, type Algoliasearch } from "algoliasearch";
import { firestore } from "firebase-admin";
import { ALGOLIA_ADMIN_KEY, ALGOLIA_APP_ID, readSecret } from "../config/secrets";
import { ALGOLIA_APP_ID_DEFAULT, type SearchKind, type SearchRecord } from "./records";

/**
 * Écriture des index Algolia (clé d'administration : jamais dans le code, secret `ALGOLIA_ADMIN_KEY` lié aux seuls
 * déclencheurs de recherche). Fine couche autour du paquet `algoliasearch` ; la décision (quoi écrire, quand) vit dans
 * `records.ts` et `sync.ts`, qui ne connaissent que cette interface (fausse dans les tests).
 */
export interface SearchIndexWriter {
  save(index: string, record: SearchRecord): Promise<void>;
  remove(index: string, objectID: string): Promise<void>;
}

/**
 * L'ÉTAT COURANT d'un document (`data()`, undefined s'il n'existe pas). Les évènements Firestore peuvent arriver dans le
 * désordre ou être rejoués : ce qui part vers Algolia vient de cette relecture, jamais de la charge de l'évènement.
 */
export interface DocumentReader {
  read(kind: SearchKind, id: string): Promise<unknown>;
}

/** Le type d'index porte le nom de sa collection (`establishments`, `wines`, `users`). */
export const firestoreReader: DocumentReader = {
  async read(kind, id) {
    return (await firestore().collection(kind).doc(id).get()).data();
  },
};

let client: Algoliasearch | undefined;

/** Client créé à la première écriture (pas au chargement du module) puis réutilisé par l'instance. */
function algolia(): Algoliasearch {
  if (client === undefined) {
    client = algoliasearch(ALGOLIA_APP_ID.value() || ALGOLIA_APP_ID_DEFAULT, readSecret(ALGOLIA_ADMIN_KEY));
  }
  return client;
}

export const algoliaWriter: SearchIndexWriter = {
  async save(index, record) {
    await algolia().saveObject({ indexName: index, body: record });
  },
  async remove(index, objectID) {
    await algolia().deleteObject({ indexName: index, objectID });
  },
};
