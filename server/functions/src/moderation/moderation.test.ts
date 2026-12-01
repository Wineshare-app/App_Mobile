import { test } from "node:test";
import * as assert from "node:assert/strict";
import { alreadyMasked, flaggedCategories, lastMessageIsMasked, maskPatch, MASKED_CONTENT, MODERATION_THRESHOLD, textToModerate } from "./moderation";

const cat = (name: string, confidence: number) => ({ name, confidence });

test("seuil : une catégorie surveillée à 0,8 ou plus est retenue, en dessous non", () => {
  assert.equal(MODERATION_THRESHOLD, 0.8);
  assert.deepEqual(flaggedCategories([cat("Toxic", 0.8)]), ["Toxic"]);
  assert.deepEqual(flaggedCategories([cat("Toxic", 0.79)]), []);
});

test("seules les catégories de toxicité comptent : Politics, Violent ou Health très probables ne masquent rien", () => {
  assert.deepEqual(flaggedCategories([cat("Politics", 0.99), cat("Violent", 0.99), cat("Health", 0.99), cat("Finance", 1)]), []);
});

test("plusieurs catégories dépassent le seuil : toutes sont rendues, dans l'ordre de la réponse", () => {
  assert.deepEqual(flaggedCategories([cat("Insult", 0.95), cat("Politics", 0.9), cat("Profanity", 0.85), cat("Derogatory", 0.4), cat("Sexual", 0.81)]), ["Insult", "Profanity", "Sexual"]);
});

test("réponse vide : rien n'est retenu", () => assert.deepEqual(flaggedCategories([]), []));

test("textToModerate : un message texte non vide, rogné", () => {
  assert.equal(textToModerate({ messageType: "text", content: "  Bonjour  " }), "Bonjour");
});

// Le paquet affiche `content` comme du texte pour « text », « media » (légende), « event » et tout type inconnu : filtrer sur
// « text » seul laisserait un client modifié contourner la modération avec un autre type.
test("textToModerate : tout type dont le contenu s'affiche comme du texte est modéré (media, event, type inconnu, type absent)", () => {
  for (const type of ["text", "media", "event", "type-inconnu", undefined]) assert.equal(textToModerate({ messageType: type, content: "bonjour" }), "bonjour", String(type));
});

test("textToModerate : audio et gif ne sont pas modérés (leur contenu est une adresse de fichier, jamais affichée comme texte)", () => {
  for (const type of ["audio", "gif"]) assert.equal(textToModerate({ messageType: type, content: "https://exemple.fr/x" }), undefined, type);
});

test("textToModerate : contenu absent, vide, blanc ou non textuel, document absent : rien à modérer", () => {
  assert.equal(textToModerate(undefined), undefined);
  assert.equal(textToModerate({ messageType: "text" }), undefined);
  assert.equal(textToModerate({ messageType: "text", content: null }), undefined);
  assert.equal(textToModerate({ messageType: "text", content: "" }), undefined);
  assert.equal(textToModerate({ messageType: "text", content: "   \n" }), undefined);
  assert.equal(textToModerate({ messageType: "text", content: 42 }), undefined);
});

test("textToModerate : un long message est modéré en entier, jamais rogné (un texte toxique placé après le début ne doit pas passer)", () => {
  const long = `${"a".repeat(1500)} insulte`;
  assert.equal(textToModerate({ messageType: "text", content: long }), long);
});

test("alreadyMasked : un message dont le texte est déjà l'avis n'est pas masqué deux fois ; le champ `moderated` écrit par un client n'y change rien", () => {
  assert.equal(alreadyMasked({ content: MASKED_CONTENT }), true);
  assert.equal(alreadyMasked({ content: "texte toxique", moderated: true }), false);
  assert.equal(alreadyMasked({ content: "texte toxique" }), false);
});

test("maskPatch : texte remplacé par l'avis, marque `moderated`, catégories gardées, rien du texte d'origine", () => {
  const patch = maskPatch(["Insult"]);
  assert.deepEqual(patch, { content: MASKED_CONTENT, moderated: true, moderationCategories: ["Insult"] });
});

test("lastMessageIsMasked : l'aperçu de la conversation est masqué si c'est ce message (même auteur, type et texte)", () => {
  const message = { senderId: "u1", messageType: "text", content: "texte toxique" };
  assert.equal(lastMessageIsMasked({ senderId: "u1", messageType: "text", content: "texte toxique", sendStatus: "send" }, message), true);
  assert.equal(lastMessageIsMasked({ senderId: "u1", messageType: "text", content: "autre texte" }, message), false);
  assert.equal(lastMessageIsMasked({ senderId: "u2", messageType: "text", content: "texte toxique" }, message), false);
  assert.equal(lastMessageIsMasked(undefined, message), false);
  assert.equal(lastMessageIsMasked("pas un objet", message), false);
});
