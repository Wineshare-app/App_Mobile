import { SEARCH_INDEXES, type SearchAction, type SearchKind, recordOf, searchAction } from "./records";
import { type DocumentReader, type SearchIndexWriter } from "./store";

/**
 * Applique à l'index d'un type l'écriture d'un document (`before`/`after` = `data()` des snapshots, undefined si le
 * document n'existe pas). L'évènement ne sert qu'à décider s'il faut agir : enregistrement identique avant/après
 * (compteurs et présence de `users`) = ni relecture ni appel Algolia. Sinon le document est RELU et c'est son état
 * courant qui part : absent ou non indexable = `remove`, sinon `save`. Un évènement en retard, rejoué ou en double
 * (un `save` après la suppression, après le masquage) converge donc vers le même état, la suppression l'emportant.
 * @returns l'action effectuée.
 */
export async function syncSearch(io: { writer: SearchIndexWriter; reader: DocumentReader }, kind: SearchKind, id: string, before: unknown, after: unknown): Promise<SearchAction> {
  if (searchAction(recordOf(kind, id, before), recordOf(kind, id, after)).kind === "skip") return { kind: "skip" };
  const current = recordOf(kind, id, await io.reader.read(kind, id));
  if (current === null) {
    await io.writer.remove(SEARCH_INDEXES[kind], id);
    return { kind: "delete", objectID: id };
  }
  await io.writer.save(SEARCH_INDEXES[kind], current);
  return { kind: "save", record: current };
}

/**
 * Une erreur d'Algolia en une ligne pour le journal : nom, statut HTTP et message, rien d'autre. Les erreurs du client
 * portent la requête (`stackTrace`, `transporterStackTrace`) donc l'enregistrement envoyé : ne jamais journaliser l'objet.
 */
export function describeError(e: unknown): string {
  const err = (e ?? {}) as { name?: unknown; status?: unknown; message?: unknown };
  const name = typeof err.name === "string" ? err.name : "Error";
  const status = typeof err.status === "number" ? ` ${err.status}` : "";
  const message = typeof err.message === "string" ? err.message.slice(0, 300) : "";
  return `${name}${status}: ${message}`;
}
