import * as path from "path";
import { type Response } from "express";
import { type Request, type CallableRequest } from "firebase-functions/v2/https";
import { type FirestoreEvent, type QueryDocumentSnapshot, type Change, type DocumentSnapshot } from "firebase-functions/v2/firestore";
import { type ScheduledEvent } from "firebase-functions/v2/scheduler";
import { type LegacyDocumentChange, type LegacyEventContext, type LegacyScheduleContext } from "./firebase";

type DefaultHandler<TArgs extends any[] = any[], TResult = any> = (...args: TArgs) => TResult;

function loadDefaultHandler<THandler extends DefaultHandler>(modulePath: string): THandler {
  const fullPath = path.join(__dirname, "..", modulePath);
  return require(fullPath).default as THandler;
}

/**
 * Les handlers appelables du skeleton font `return { error: e }` au lieu de lever : l'erreur brute repartirait vers l'appelant,
 * même non connecté — sur panne réseau de MailerSend elle porte `config.headers.Authorization` (la clé d'API) et le corps de l'e-mail.
 * Seul son code sort. La réponse reste un objet `{ error }`, ni exception ni booléen : les apps lisent toute réponse non booléenne
 * comme « false » et s'appuient dessus (`emailIsAlreadyUsed` rend `{ error }` pour une adresse inconnue).
 * Une HttpsError LEVÉE ne passe pas par ici.
 */
export function sanitizeCallableResult(result: unknown): unknown {
  if (typeof result !== "object" || result === null || !("error" in result)) return result;
  const code = (result.error as { code?: unknown } | null | undefined)?.code;
  return { error: { code: typeof code === "string" ? code : "internal" } };
}

export function callableAdapter<TData = any, TResult = any>(modulePath: string) {
  return async (request: CallableRequest<TData>): Promise<TResult> => {
    // `request` en second argument : un handler qui a besoin de `request.auth` (recordStat) le lit,
    // les handlers existants ne déclarent qu'un paramètre et l'ignorent.
    const handler = loadDefaultHandler<(data: TData, request: CallableRequest<TData>) => Promise<TResult> | TResult>(modulePath);
    return sanitizeCallableResult(await handler(request.data, request)) as TResult;
  };
}

/** Endpoint HTTP : la forme des handlers `https_requests/` et de leurs enveloppes (runtime/rate_limit.ts, runtime/landing_guard.ts). */
export type HttpHandler = (request: Request, response: Response) => Promise<void> | void;

export function requestAdapter(modulePath: string) {
  return async (request: Request, response: Response): Promise<void> => {
    const handler = loadDefaultHandler<HttpHandler>(modulePath);
    await handler(request, response);
  };
}

export function documentCreatedAdapter<T = any>(modulePath: string) {
  return async (event: FirestoreEvent<QueryDocumentSnapshot | undefined>): Promise<void> => {
    if (event.data == null) {
      return;
    }

    const handler = loadDefaultHandler<(snapshot: QueryDocumentSnapshot, context: LegacyEventContext) => Promise<void> | void>(modulePath);
    await handler(event.data, { params: event.params ?? {} });
  };
}

export function documentDeletedAdapter<T = any>(modulePath: string) {
  return async (event: FirestoreEvent<DocumentSnapshot | undefined>): Promise<void> => {
    if (event.data == null) {
      return;
    }

    const handler = loadDefaultHandler<(snapshot: DocumentSnapshot, context: LegacyEventContext) => Promise<void> | void>(modulePath);
    await handler(event.data, { params: event.params ?? {}, time: event.time });
  };
}

export function documentUpdatedAdapter<T = any>(modulePath: string) {
  return async (event: FirestoreEvent<Change<DocumentSnapshot> | undefined>): Promise<void> => {
    if (event.data == null) {
      return;
    }

    const handler = loadDefaultHandler<(snapshot: LegacyDocumentChange<DocumentSnapshot>, context: LegacyEventContext) => Promise<void> | void>(modulePath);
    await handler(
      {
        before: event.data.before,
        after: event.data.after,
      },
      { params: event.params ?? {} }
    );
  };
}

/** Création, modification ou suppression (spec profil v2 §3.4) : `before`/`after` peuvent ne pas exister. */
export function documentWrittenAdapter(modulePath: string) {
  return async (event: FirestoreEvent<Change<DocumentSnapshot> | undefined>): Promise<void> => {
    if (event.data == null) {
      return;
    }

    const handler = loadDefaultHandler<(snapshot: LegacyDocumentChange<DocumentSnapshot>, context: LegacyEventContext) => Promise<void> | void>(modulePath);
    await handler({ before: event.data.before, after: event.data.after }, { params: event.params ?? {} });
  };
}

export function scheduleAdapter(modulePath: string) {
  return async (event: ScheduledEvent): Promise<void> => {
    const handler = loadDefaultHandler<(context: LegacyScheduleContext) => Promise<void> | void>(modulePath);
    await handler({
      params: {},
      jobName: event.jobName,
      scheduleTime: event.scheduleTime,
    });
  };
}
