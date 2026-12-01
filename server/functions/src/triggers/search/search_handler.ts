import { firestore } from "firebase-admin";
import { type LegacyDocumentChange, type LegacyEventContext, logger } from "../../runtime/firebase";
import { SEARCH_INDEXES, type SearchKind } from "../../search/records";
import { algoliaWriter, type DocumentReader, firestoreReader, type SearchIndexWriter } from "../../search/store";
import { describeError, syncSearch } from "../../search/sync";

/**
 * Corps commun des trois déclencheurs de recherche (spec Algolia) : `establishments/{id}`, `wines/{id}`, `users/{id}` écrit →
 * l'index du type reçoit l'enregistrement de l'état COURANT du document (relu : un évènement en retard ne ressuscite rien), le perd,
 * ou n'est pas appelé si l'enregistrement n'a pas changé (voir `syncSearch`).
 * Sans `retry` (échec journalisé, jamais rejoué) : une écriture perdue se rattrape par `npm run algolia:reindex`.
 * `users` est écrit à chaque changement de présence et de compteur : le déclencheur s'exécute alors sans appel Algolia ni
 * lecture.
 */
export function searchHandler(kind: SearchKind, name: string, writer: SearchIndexWriter = algoliaWriter, reader: DocumentReader = firestoreReader) {
  return async (change: LegacyDocumentChange<firestore.DocumentSnapshot>, context: LegacyEventContext): Promise<void> => {
    const id = context.params.id;
    if (typeof id !== "string") throw new Error(`${name} : identifiant du document absent (le chemin du déclencheur doit porter {id})`);
    try {
      await syncSearch({ writer, reader }, kind, id, change.before.data(), change.after.data());
    } catch (e) {
      // Ni l'enregistrement ni la requête (portés par l'erreur d'Algolia) ne sortent d'ici : relancer une erreur neuve.
      const message = describeError(e);
      logger.error(`[Error] ${name} : ${SEARCH_INDEXES[kind]}/${id} : ${message}`);
      throw new Error(`${name} : ${message}`);
    }
  };
}
