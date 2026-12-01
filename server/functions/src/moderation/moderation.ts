/**
 * Modération des messages du chat (spec modération des messages) — logique pure, sans Firebase ni réseau, testée par
 * `moderation.test.ts`. L'API Google Cloud Natural Language (`documents:moderateText`) note chaque message par catégorie
 * (0 à 1) ; au-delà du seuil dans une catégorie de toxicité, le texte est remplacé par un avis.
 */

export interface ModerationCategory {
  name: string;
  confidence: number;
}

/**
 * Les catégories de l'API qui correspondent à la toxicité demandée au CDC (équivalents Perspective : TOXICITY, INSULT,
 * PROFANITY, IDENTITY_ATTACK, SEXUALLY_EXPLICIT). Les autres (Politics, Violent, Health, Finance, Death…) décrivent un sujet, pas
 * une agression : « ce vin est une tuerie » ou une discussion sur la santé ne doivent rien masquer.
 * Seuil et liste se règlent ici ; l'API ne recommande aucune valeur.
 */
export const MODERATED_CATEGORIES: readonly string[] = ["Toxic", "Insult", "Profanity", "Derogatory", "Sexual"];
export const MODERATION_THRESHOLD = 0.8;

/** Le texte qui remplace un message masqué, chez l'expéditeur comme chez le destinataire. */
export const MASKED_CONTENT = "Message masqué par la modération.";

/**
 * Les seuls types dont `content` n'est jamais affiché comme du texte (une adresse de fichier). Tous les autres sont modérés : le paquet
 * de chat affiche `content` pour « text », « media » (légende), « event » et tout type inconnu (repli sur le rendu texte). Une liste
 * blanche de « text » laisserait un client modifié contourner la modération en changeant le type.
 */
const FILE_TYPES: readonly string[] = ["audio", "gif"];

/** Les catégories surveillées dont le score atteint le seuil, dans l'ordre de la réponse. */
export function flaggedCategories(categories: readonly ModerationCategory[], threshold: number = MODERATION_THRESHOLD): string[] {
  return categories.filter((c) => MODERATED_CATEGORIES.includes(c.name) && c.confidence >= threshold).map((c) => c.name);
}

/**
 * Le texte d'un message à modérer, ou `undefined` s'il n'y en a pas (contenu absent, vide ou non textuel ; vocal et gif).
 * Jamais rogné : un texte toxique placé après le début d'un long message ne doit pas passer. La longueur est bornée par les règles
 * Firestore (2000 caractères à la création), qui bornent aussi la facture de l'API (par tranche de 100 caractères).
 */
export function textToModerate(message: Record<string, unknown> | undefined): string | undefined {
  if (typeof message?.content !== "string" || FILE_TYPES.includes(String(message.messageType))) return undefined;
  const text = message.content.trim();
  return text === "" ? undefined : text;
}

/**
 * `true` si le texte du message est déjà l'avis de modération (rejeu du déclencheur). Se fonde sur le texte et NON sur `moderated` :
 * ce champ est écrit par le client à la création et un client modifié le fixerait à `true` pour passer entre les mailles.
 */
export function alreadyMasked(message: Record<string, unknown>): boolean {
  return message.content === MASKED_CONTENT;
}

/** Ce qu'on écrit sur le message masqué : l'avis, la marque, les catégories. Le texte d'origine n'est conservé nulle part. */
export function maskPatch(flagged: readonly string[]): { content: string; moderated: true; moderationCategories: string[] } {
  return { content: MASKED_CONTENT, moderated: true, moderationCategories: [...flagged] };
}

/** `true` si l'aperçu de la conversation (`lastMessage`) est ce message : même auteur, même type, même texte. */
export function lastMessageIsMasked(lastMessage: unknown, message: Record<string, unknown>): boolean {
  if (typeof lastMessage !== "object" || lastMessage === null) return false;
  const last = lastMessage as Record<string, unknown>;
  return last.senderId === message.senderId && last.messageType === message.messageType && last.content === message.content;
}
