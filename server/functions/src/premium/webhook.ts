import { type Response } from "express";
import { logger, type Request } from "../runtime/firebase";
import { type AccountState, type Decision, type Update, decide, decideTransfer, parseEvent, shouldProcess, transferAccountsOf } from "./premium";
import { isAuthorized } from "./webhook_auth";

export interface WebhookDeps {
  /** Secret `REVENUECAT_WEBHOOK_AUTH` (undefined s'il n'est pas configuré). */
  secret: () => string | undefined;
  /** Écrit une mise à jour ; false si elle est sans effet (évènement rejoué ou plus ancien). */
  apply: (update: Update) => Promise<boolean>;
  /** `revenuecat.acceptSandbox` de `app_config/metadata`, lu à chaque évènement (fermé par défaut). */
  acceptSandbox: () => Promise<boolean>;
  /**
   * Transfert : lit l'état de ces comptes, applique `decideFrom` à cet état et écrit le résultat, le tout dans UNE
   * transaction (`decideFrom` peut être rejouée si elle est relancée : elle doit rester pure).
   */
  applyTransfer: (uids: string[], decideFrom: (states: Map<string, AccountState>) => Decision) => Promise<Decision>;
  now: () => number;
}

/**
 * Webhook RevenueCat : 405 hors POST, 401 si l'en-tête n'est pas le secret, 400 si la charge utile n'a pas d'évènement
 * identifiable, 200 pour un évènement traité ou ignoré volontairement (SANDBOX/TEST_STORE tant que `acceptSandbox` n'est pas
 * vrai, octroi sans expiration future, transfert sans durée connue…), 500 si une lecture ou une écriture échoue (RevenueCat réessaie).
 * Les dépendances sont injectées pour tester les codes de réponse sans Firebase.
 */
export const webhookHandler =
  ({ secret, apply, acceptSandbox, applyTransfer, now }: WebhookDeps) =>
  async (request: Request, response: Response): Promise<void> => {
    if (request.method !== "POST") {
      response.status(405).set("Allow", "POST").send({ error: "method not allowed" });
      return;
    }
    if (!isAuthorized(request.get("Authorization"), secret())) {
      logger.warn("[revenueCatWebhook] refusé : en-tête Authorization incorrect ou secret non configuré");
      response.status(401).send({ error: "unauthorized" });
      return;
    }
    const event = parseEvent(request.body);
    if (event == null) {
      logger.warn("[revenueCatWebhook] charge utile sans évènement identifiable");
      response.status(400).send({ error: "invalid payload" });
      return;
    }
    try {
      if (!shouldProcess(event, await acceptSandbox())) {
        logger.info(`[revenueCatWebhook] ${event.type} ${event.id} ignoré : évènement ${String(event.environment)}/${String(event.store)} et revenuecat.acceptSandbox n'est pas true`);
        response.status(200).send({ received: true });
        return;
      }
      const nowMs = now();
      const accounts = transferAccountsOf(event);
      let decision: Decision;
      let applied = 0;
      if (accounts.length > 0) {
        decision = await applyTransfer(accounts, (states) => decideTransfer(event, nowMs, states));
        applied = decision.updates.length;
      } else {
        decision = decide(event, nowMs);
        for (const update of decision.updates) if (await apply(update)) applied++;
      }
      for (const reason of decision.refused) logger.warn(`[revenueCatWebhook] ${event.type} ${event.id} : ${reason}`);
      logger.info(`[revenueCatWebhook] ${event.type} ${event.id} : ${applied}/${decision.updates.length} compte(s) mis à jour`);
      response.status(200).send({ received: true });
    } catch (e) {
      logger.error(`[revenueCatWebhook] traitement impossible pour ${event.type} ${event.id}`, e);
      response.status(500).send({ error: "write failed" });
    }
  };
