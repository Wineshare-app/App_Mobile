import * as admin from "firebase-admin";
import { logger } from "firebase-functions/v2";
import { CloudEvent } from "firebase-functions/v2";
import { MessagePublishedData } from "firebase-functions/v2/pubsub";

interface BudgetMessage {
  costAmount: number;
  budgetAmount: number;
  budgetDisplayName?: string;
}

const isAmount = (value: unknown): value is number => typeof value === "number" && Number.isFinite(value);

/**
 * Coupe la facturation du projet (retour au plan Spark) quand la dépense
 * dépasse le montant du budget GCP lié au topic Pub/Sub.
 *
 * ATTENTION : détacher le compte de facturation stoppe immédiatement tous les
 * services payants (Cloud Functions, Storage hors US, etc.). C'est voulu :
 * c'est un coupe-circuit.
 *
 * Prérequis IAM : le service account des functions doit avoir le rôle
 * "Project Billing Manager" (roles/billing.projectManager) sur le projet.
 */
export async function onBudgetAlertHandler(
  event: CloudEvent<MessagePublishedData>
): Promise<void> {
  const data = event.data.message.json as Partial<BudgetMessage> | undefined;
  // Seul un message de budget complet (deux montants numériques) peut couper la facturation.
  if (!isAmount(data?.costAmount) || !isAmount(data?.budgetAmount)) {
    logger.error("Message de budget ignoré : montants absents ou non numériques.");
    return;
  }
  logger.info(
    `Budget "${data.budgetDisplayName ?? "?"}" : coût ${data.costAmount} / plafond ${data.budgetAmount}`
  );
  if (data.costAmount <= data.budgetAmount) {
    return;
  }

  // 1. Bascule l'app en maintenance (Firestore reste lisible en plan Spark,
  // les apps affichent « Application en maintenance »)
  try {
    await admin
      .firestore()
      .doc("app_config/metadata")
      .set({ maintenance: true }, { merge: true });
    logger.warn("app_config/metadata.maintenance = true");
  } catch (e) {
    logger.error(`Échec écriture du flag maintenance : ${e}`);
  }

  // 2. Détache la facturation → retour au plan Spark
  const projectId = process.env.GCLOUD_PROJECT;
  const token = await admin.app().options.credential?.getAccessToken();
  const res = await fetch(
    `https://cloudbilling.googleapis.com/v1/projects/${projectId}/billingInfo`,
    {
      method: "PUT",
      headers: {
        Authorization: `Bearer ${token?.access_token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({ billingAccountName: "" }),
    }
  );
  if (!res.ok) {
    logger.error(
      `Échec du détachement de la facturation : ${res.status} ${await res.text()}`
    );
    return;
  }
  logger.warn(
    `Facturation détachée — projet ${projectId} repassé en plan Spark (dépense ${data.costAmount} > ${data.budgetAmount}).`
  );
}
