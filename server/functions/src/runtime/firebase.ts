import * as functionsLogger from "firebase-functions/logger";
import { redactLogArgs } from "./redact";

const masked =
  (write: (...args: unknown[]) => void) =>
  (...args: unknown[]): void =>
    write(...redactLogArgs(args));

/**
 * Journal de tout `src` : chaque argument est masqué (runtime/redact.ts) avant d'atteindre `firebase-functions/logger`,
 * parce que les handlers du skeleton, non modifiables, y écrivent liens d'action, jetons et erreurs HTTP entières.
 * Seules les quatre méthodes appelées dans `src` sont exposées. Importer `firebase-functions/logger` directement contourne le masquage.
 */
export const logger = {
  log: masked(functionsLogger.log),
  info: masked(functionsLogger.info),
  warn: masked(functionsLogger.warn),
  error: masked(functionsLogger.error),
};

export { HttpsError, type CallableRequest, type Request } from "firebase-functions/v2/https";

export interface LegacyEventContext<P extends Record<string, string> = Record<string, string>> {
  params: P;
  /** Horodatage CloudEvent (ISO 8601) de l'évènement déclencheur, absent des handlers plus anciens. */
  time?: string;
}

export interface LegacyScheduleContext extends LegacyEventContext {
  jobName?: string;
  scheduleTime?: string;
}

export interface LegacyDocumentChange<T> {
  before: T;
  after: T;
}
