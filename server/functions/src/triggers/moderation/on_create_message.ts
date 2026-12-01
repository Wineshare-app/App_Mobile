import * as admin from "firebase-admin";
import { firestore } from "firebase-admin";
import { type LegacyEventContext, logger } from "../../runtime/firebase";
import { moderateText } from "../../moderation/client";
import { flaggedCategories, textToModerate } from "../../moderation/moderation";
import { maskMessage } from "../../moderation/store";

/** Jeton OAuth du compte de service de la fonction (portée cloud-platform), comme le coupe-circuit de facturation. */
async function accessToken(): Promise<string> {
  const token = await admin.app().options.credential?.getAccessToken();
  if (token === undefined) throw new Error("aucun identifiant d'application");
  return token.access_token;
}

/**
 * tchat/{id}/messages/{id} créé → l'API Google Cloud Natural Language note le texte ; si une catégorie de toxicité atteint le
 * seuil, le texte est remplacé par un avis chez les deux participants (spec modération des messages). Les photos, vocaux, gifs et
 * évènements ne sont pas modérés.
 * La modération ne bloque jamais le chat : à la moindre panne (API non activée, réseau, délai), le message reste tel quel, sans
 * nouvelle tentative, et l'erreur est journalisée SANS le texte du message.
 */
export default async (snap: firestore.DocumentSnapshot, context: LegacyEventContext) => {
  const text = textToModerate(snap.data());
  if (text === undefined) return;
  try {
    const flagged = flaggedCategories(await moderateText({ getToken: accessToken, text }));
    if (flagged.length === 0) return;
    if (await maskMessage(snap.ref, flagged)) logger.info(`[moderation] message ${snap.id} de ${context.params.tchatId} masqué (${flagged.join(", ")})`);
  } catch (e) {
    logger.error(`[Error] onCreateMessageModeration ${context.params.tchatId}/${snap.id}: ${e instanceof Error ? e.message : "erreur inconnue"}`);
  }
};
