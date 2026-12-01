import { firestore } from "firebase-admin";
import { alreadyMasked, lastMessageIsMasked, MASKED_CONTENT, maskPatch } from "./moderation";

/**
 * Remplace le texte du message par l'avis de modération, et l'aperçu de la conversation (`lastMessage`) si c'est ce message.
 * Transaction : le message est relu (un rejeu sur un message déjà masqué n'écrit rien) et l'aperçu n'est touché que s'il porte
 * encore ce texte. Renvoie `true` si le message a été masqué.
 */
export async function maskMessage(messageRef: firestore.DocumentReference, flagged: readonly string[]): Promise<boolean> {
  const tchatRef = messageRef.parent.parent;
  return messageRef.firestore.runTransaction(async (tx) => {
    const message = await tx.get(messageRef);
    const data = message.data();
    if (data === undefined || alreadyMasked(data)) return false;
    const tchat = tchatRef === null ? undefined : await tx.get(tchatRef);
    tx.update(messageRef, maskPatch(flagged));
    if (tchatRef !== null && tchat !== undefined && lastMessageIsMasked(tchat.data()?.lastMessage, data)) tx.update(tchatRef, { "lastMessage.content": MASKED_CONTENT });
    return true;
  });
}
