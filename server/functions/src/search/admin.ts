import { type Algoliasearch } from "algoliasearch";
import { SEARCH_INDEXES, type SearchKind, type SearchRecord } from "./records";
import { settingsFor, synonymsFor } from "./settings";

/**
 * Opérations d'administration des index, pour `tool/algolia/reindex.mjs` (clé d'administration dans son environnement).
 * Écrites ici, en TypeScript, pour que `tsc` vérifie les noms et les paramètres contre le paquet `algoliasearch`
 * (aucune clé n'est disponible pour les essayer) et pour les tester avec un faux client.
 */
export type AdminClient = Pick<Algoliasearch, "setSettings" | "saveSynonyms" | "replaceAllObjects" | "waitForTask">;

/** Lots de `replaceAllObjects` (au plus 1000 enregistrements par lot, c'est aussi le défaut de la bibliothèque). */
const BATCH_SIZE = 1000;

/**
 * Réglages puis synonymes d'un index, remplaçant les synonymes existants : relancer donne le même résultat. Attend la fin
 * des deux tâches, pour que la copie des réglages de `replaceAllObjects` parte d'un index à jour.
 */
export async function applySettings(client: AdminClient, kind: SearchKind): Promise<void> {
  const indexName = SEARCH_INDEXES[kind];
  const settings = await client.setSettings({ indexName, indexSettings: settingsFor(kind) });
  const synonyms = await client.saveSynonyms({ indexName, synonymHit: synonymsFor(kind), replaceExistingSynonyms: true });
  await client.waitForTask({ indexName, taskID: settings.taskID });
  await client.waitForTask({ indexName, taskID: synonyms.taskID });
}

/**
 * Remplace TOUT l'index par ces enregistrements (copie dans un index temporaire puis bascule : les recherches en cours ne
 * voient jamais un index à moitié rempli, et les objets sans document indexable disparaissent). Sans enregistrement,
 * l'index est laissé intact : `replaceAllObjects` le viderait, et un Firestore vide ou mal pointé ne doit pas le faire.
 * @returns le nombre d'enregistrements écrits.
 */
export async function replaceIndex(client: AdminClient, kind: SearchKind, records: SearchRecord[]): Promise<number> {
  if (records.length === 0) return 0;
  await client.replaceAllObjects({ indexName: SEARCH_INDEXES[kind], objects: records, batchSize: BATCH_SIZE });
  return records.length;
}
