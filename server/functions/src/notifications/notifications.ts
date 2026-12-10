/**
 * Notifications internes — logique pure (spec notifications internes, contrat de données), sans Firebase, testée par
 * `notifications.test.ts`. Un document `users/{destinataire}/notifications/{id}` est construit ici ; `store.ts` l'écrit.
 */

import { isValidTargetId } from "../stats/stats_keys";

export type NotificationType =
  | "like"
  | "comment"
  | "reply"
  | "post"
  | "share"
  | "new_post"
  | "friend_request"
  | "friend_accepted"
  | "friend_declined"
  | "event_updated"
  | "event_cancelled"
  | "event_reminder"
  | "event_joined"
  | "follow";

/** Contenu du document `users/{destinataire}/notifications/{id}` ; le serveur y ajoute `sendAt` à l'écriture. */
export interface NotificationDoc {
  type: NotificationType;
  title: string;
  body: string;
  avatarUrl: string | null;
  excerpt?: string;
  route: string | null;
  actorId: string | null;
  isRead: false;
}

/** `id` déterministe (écriture `create` : un doublon est ignoré) ; `push` = le serveur envoie aussi le push. */
export interface Notif {
  id: string;
  push: boolean;
  doc: NotificationDoc;
}

export interface Addressed {
  to: string;
  notif: Notif;
}

/** Auteur d'une action : identifiant, nom affiché et photo. */
export interface Actor {
  id: string;
  name: string;
  avatarUrl: string | null;
}

/** Établissement qui signe une notification d'évènement. */
export interface Brand {
  name: string;
  logoUrl: string | null;
  ownerUid: string | null;
}

const EXCERPT_MAX = 140;
const ANONYMOUS = "Quelqu'un";
const APP_NAME = "WineShare";

const trimmed = (v: unknown): string => (typeof v === "string" ? v.trim() : "");
const nonEmpty = (v: unknown): string | undefined => (typeof v === "string" && v !== "" ? v : undefined);

/**
 * L'URL, si c'est une URL `https://` valide, sinon null. Les photos sont écrites par les clients : ni `http`, ni
 * `javascript:`, ni `data:`. Pas de restriction au bucket Storage (elle écarterait des photos de comptes sociaux).
 */
function httpsUrl(v: unknown): string | null {
  const s = trimmed(v);
  try {
    return new URL(s).protocol === "https:" ? s : null;
  } catch {
    return null;
  }
}

/**
 * Nom et photo d'un compte, à lire dans `users/{uid}` (document de confiance) et JAMAIS dans le `sender` d'un commentaire
 * ou le `author` d'un post, que le client écrit librement. Client : « Prénom Nom ». Pro : le `pseudo`, qui porte le nom
 * de la fiche (sa photo de profil est le logo) ; sans pseudo, repli sur l'identité. Miniature de préférence, comme le client.
 */
export function actorOf(id: string, user: unknown): Actor {
  const u = (user ?? {}) as Record<string, unknown>;
  const img = (u.userProfileImage ?? {}) as Record<string, unknown>;
  const identity = [trimmed(u.firstname), trimmed(u.lastname)].filter((s) => s !== "").join(" ");
  const name = u.userType === "pro" ? trimmed(u.pseudo) || identity : identity;
  return { id, name: name || ANONYMOUS, avatarUrl: httpsUrl(img.compressedUrl) ?? httpsUrl(img.url) };
}

/** Chemin de destination, sinon null : le client ne suit que `^/(post|user|event|establishment)/[A-Za-z0-9_-]+$`. */
export function routeOf(kind: "post" | "user" | "event" | "establishment", id: unknown): string | null {
  return typeof id === "string" && /^[A-Za-z0-9_-]+$/.test(id) ? `/${kind}/${id}` : null;
}

/** Début du commentaire, 140 caractères au plus (« … » compris), coupé par caractère entier ; rien si vide. */
export function excerptOf(text: unknown): string | undefined {
  const t = trimmed(text);
  if (t === "") return undefined;
  const chars = [...t];
  return chars.length <= EXCERPT_MAX ? t : `${chars.slice(0, EXCERPT_MAX - 1).join("")}…`;
}

function notif(id: string, push: boolean, actor: Actor, type: NotificationType, body: string, route: string | null, excerpt?: string): Notif {
  return {
    id,
    push,
    doc: { type, title: actor.name, body, avatarUrl: actor.avatarUrl, ...(excerpt === undefined ? {} : { excerpt }), route, actorId: actor.id, isRead: false },
  };
}

/** J'aime : à l'auteur du post, jamais à soi-même. */
export function likeNotif(p: { postId: string; postAuthorId: unknown; actor: Actor }): Addressed | null {
  const to = nonEmpty(p.postAuthorId);
  if (to === undefined || to === p.actor.id) return null;
  return { to, notif: notif(`like-${p.postId}-${p.actor.id}`, true, p.actor, "like", "a aimé votre publication.", routeOf("post", p.postId)) };
}

/**
 * Publication créée chez un établissement : au propriétaire de la fiche (`ownerId`), jamais à l'auteur lui-même. Id
 * `post-{postId}` : un rejeu retombe sur le même document. Un identifiant d'établissement qui n'est pas simple donne une
 * notification sans route (le titulaire l'a quand même, le tap ne fait rien).
 */
export function postNotif(p: { postId: string; establishmentId: unknown; ownerId: unknown; authorId: unknown; actor: Actor; description: unknown }): Addressed | null {
  const to = isValidTargetId(p.ownerId) ? p.ownerId : undefined; // lu dans une fiche, puis employé dans un chemin : un '/' le ferait changer de document
  if (to === undefined || to === p.authorId) return null;
  return {
    to,
    notif: notif(`post-${p.postId}`, true, p.actor, "post", "a publié une dégustation chez vous.", routeOf("establishment", p.establishmentId), excerptOf(p.description)),
  };
}

/**
 * Inscription à un évènement : au propriétaire de la fiche (`ownerId`), jamais à l'inscrit lui-même. Id
 * `event_joined-{évènement}-{inscrit}` : un rejeu retombe sur le même document. La route mène à la fiche (la liste
 * blanche du pro ne suit que sa propre fiche, pas `/event`).
 */
export function eventJoinedNotif(p: { eventId: string; title: string; establishmentId: unknown; ownerId: unknown; actor: Actor }): Addressed | null {
  const to = isValidTargetId(p.ownerId) ? p.ownerId : undefined;
  if (to === undefined || to === p.actor.id) return null;
  return { to, notif: notif(`event_joined-${p.eventId}-${p.actor.id}`, true, p.actor, "event_joined", `s'est inscrit à « ${p.title} ».`, routeOf("establishment", p.establishmentId)) };
}

/**
 * Partage : à l'auteur du post, jamais à soi-même. Id `share-{postId}-{uid}` : une seule entrée par compte et par publication,
 * quel que soit le nombre de partages (le déclencheur ne tire que sur la création de `posts/{postId}/shares/{uid}`). Le destinataire
 * sert de chemin Firestore : un identifiant qui n'est pas simple donne null.
 */
export function shareNotif(p: { postId: string; postAuthorId: unknown; actor: Actor }): Addressed | null {
  const to = isValidTargetId(p.postAuthorId) ? p.postAuthorId : undefined;
  if (to === undefined || to === p.actor.id) return null;
  return { to, notif: notif(`share-${p.postId}-${p.actor.id}`, true, p.actor, "share", "a partagé votre publication.", routeOf("post", p.postId)) };
}

/**
 * Nouvel abonné : à la personne suivie (`followedId`), jamais à soi-même. Id `follow-{suivi}-{abonné}` : se réabonner après
 * s'être désabonné ne renotifie pas. La route mène au profil de l'abonné.
 */
export function followNotif(p: { followedId: unknown; actor: Actor }): Addressed | null {
  const to = isValidTargetId(p.followedId) ? p.followedId : undefined;
  if (to === undefined || to === p.actor.id) return null;
  return { to, notif: notif(`follow-${to}-${p.actor.id}`, true, p.actor, "follow", "s'est abonné à votre profil.", routeOf("user", p.actor.id)) };
}

/** Abonnés notifiés au plus par publication (borne du nombre d'écritures d'une publication). */
export const NEW_POST_MAX_RECIPIENTS = 100;

/**
 * Nouvelle publication, le même document pour chaque abonné de l'auteur. Id `new_post-{auteur}-{jour}` (jour de Paris) : un
 * abonné reçoit AU PLUS UNE entrée par auteur et par jour, la première publication du jour ; les suivantes sont ignorées.
 */
export function newPostNotif(p: { postId: string; actor: Actor; day: string }): Notif {
  return notif(`new_post-${p.actor.id}-${p.day}`, true, p.actor, "new_post", "a publié une nouvelle dégustation.", routeOf("post", p.postId));
}

/** Id de l'entrée `comment` / `reply` d'un commentaire, identique dans chaque boîte ; la suppression du commentaire la retrouve par lui. */
export const commentNotifId = (commentId: string): string => `comment-${commentId}`;

/**
 * Commentaire : l'auteur du commentaire parent reçoit `reply`, l'auteur du post `comment`. Réponse prioritaire : si
 * c'est la même personne, elle ne reçoit que `reply`. Jamais de notification à l'auteur du commentaire lui-même.
 * Les deux documents portent le même id (`comment-{commentId}`) dans deux boîtes différentes.
 */
export function commentNotifs(p: { postId: string; commentId: string; postAuthorId: unknown; parentAuthorId: unknown; actor: Actor; text: unknown }): Addressed[] {
  const parent = nonEmpty(p.parentAuthorId);
  const author = nonEmpty(p.postAuthorId);
  const make = (to: string, type: "comment" | "reply", body: string): Addressed => ({
    to,
    notif: notif(commentNotifId(p.commentId), true, p.actor, type, body, routeOf("post", p.postId), excerptOf(p.text)),
  });
  const out: Addressed[] = [];
  if (parent !== undefined && parent !== p.actor.id) out.push(make(parent, "reply", "a répondu à votre commentaire."));
  if (author !== undefined && author !== p.actor.id && author !== parent) out.push(make(author, "comment", "a laissé un commentaire."));
  return out;
}

export interface FriendshipEvent {
  type: "friend_request" | "friend_accepted";
  /** Qui agit : l'expéditeur pour une demande, le destinataire de la demande pour une acceptation. */
  actorId: string;
  /** Qui est notifié. */
  to: string;
}

/**
 * `friendships/{pair}` avant/après → l'évènement à notifier, sinon null. Création `pending` = demande ; `pending` →
 * `accepted` = acceptation. Refuser, annuler ou retirer SUPPRIME le document : rien. Un document du seed est ignoré.
 */
export function friendshipEvent(before: unknown, after: unknown): FriendshipEvent | null {
  const a = after as Record<string, unknown> | null | undefined;
  if (a == null || a.seed === true) return null;
  const from = nonEmpty(a.from);
  const to = nonEmpty(a.to);
  if (from === undefined || to === undefined || from === to) return null;
  if (before == null) return a.status === "pending" ? { type: "friend_request", actorId: from, to } : null;
  const wasPending = (before as Record<string, unknown>).status === "pending";
  return wasPending && a.status === "accepted" ? { type: "friend_accepted", actorId: to, to: from } : null;
}

/** Demande d'ami ou acceptation, au profil de l'auteur. Pas de push serveur : le client envoie déjà celui des amis. */
export function friendNotif(p: { type: FriendshipEvent["type"]; pairId: string; actor: Actor; to: string }): Addressed {
  const body = p.type === "friend_request" ? "vous a envoyé une demande d'ami." : "a accepté votre demande d'ami.";
  return { to: p.to, notif: notif(`${p.type}-${p.pairId}`, false, p.actor, p.type, body, routeOf("user", p.actor.id)) };
}

/** Id du document `friendships` d'une paire : les deux uids triés, joints par « _ » (même formule que les règles et le client). */
export const pairIdOf = (a: string, b: string): string => (a < b ? `${a}_${b}` : `${b}_${a}`);

/**
 * Refus d'une demande d'ami : l'expéditeur à notifier, ou null. Seul le DESTINATAIRE d'une demande EN ATTENTE refuse : l'expéditeur
 * annule (rien à notifier), une amitié acceptée se retire. Les deux uids servent de chemins Firestore : ils doivent être simples.
 */
export function declineTarget(friendship: unknown, caller: string): string | null {
  const f = (friendship ?? {}) as Record<string, unknown>;
  if (f.status !== "pending" || f.to !== caller || !isValidTargetId(f.from) || f.from === caller) return null;
  return f.from;
}

/** Refus d'ami, à l'expéditeur, interne seulement (absent du CDC côté push). Id par paire : un second refus ne renotifie pas. */
export function declinedNotif(p: { pairId: string; actor: Actor; to: string }): Addressed {
  return { to: p.to, notif: notif(`friend_declined-${p.pairId}`, false, p.actor, "friend_declined", "a refusé votre demande d'ami.", routeOf("user", p.actor.id)) };
}

/** Nom, logo et propriétaire d'un `establishments/{id}` ; le nom de l'évènement (`establishmentName`) sert de repli. */
export function brandOf(establishment: unknown, fallbackName: unknown): Brand {
  const e = (establishment ?? {}) as Record<string, unknown>;
  return { name: trimmed(e.name) || trimmed(fallbackName), logoUrl: httpsUrl(e.logoUrl), ownerUid: nonEmpty(e.ownerUid) ?? null };
}

/**
 * Évènement modifié ou annulé, le même document pour chaque inscrit (le push groupé existant part ailleurs).
 * Un évènement annulé n'existe plus : la route mène à l'établissement. Modifié : id horodaté (une nouvelle date
 * = une nouvelle entrée) avec l'instant de l'écriture, pour qu'un rejeu retrouve le même id.
 */
export function eventNotif(p: { type: "event_updated" | "event_cancelled"; eventId: string; establishmentId: unknown; brand: Brand; body: string; tsMillis: number }): Notif {
  const updated = p.type === "event_updated";
  return {
    id: updated ? `event_updated-${p.eventId}-${p.tsMillis}` : `event_cancelled-${p.eventId}`,
    push: false,
    doc: {
      type: p.type,
      title: p.brand.name || APP_NAME,
      body: p.body,
      avatarUrl: p.brand.logoUrl,
      route: updated ? routeOf("event", p.eventId) : routeOf("establishment", p.establishmentId),
      actorId: p.brand.ownerUid,
      isRead: false,
    },
  };
}

const HOUR_MS = 3_600_000;

/**
 * Les évènements à rappeler à cet instant : ceux qui commencent dans 23 à 25 heures. La fenêtre (2 h) est plus large que le pas
 * de la fonction planifiée (1 h) : chaque évènement y passe deux fois, l'id idempotent de l'entrée évite le doublon, et un passage
 * manqué est rattrapé par le suivant.
 */
export function reminderWindow(now: Date): { from: Date; to: Date } {
  return { from: new Date(now.getTime() + 23 * HOUR_MS), to: new Date(now.getTime() + 25 * HOUR_MS) };
}

/** Rappel « dans 24 h », le même document pour chaque inscrit (le push groupé part avec `notifyParticipants`). Id `event_reminder-{évènement}`. */
export function reminderNotif(p: { eventId: string; brand: Brand; title: string; range: string }): Notif {
  return {
    id: `event_reminder-${p.eventId}`,
    push: false,
    doc: {
      type: "event_reminder",
      title: p.brand.name || APP_NAME,
      body: `Rappel : « ${p.title} » a lieu dans 24 h, ${p.range}.`,
      avatarUrl: p.brand.logoUrl,
      route: routeOf("event", p.eventId),
      actorId: p.brand.ownerUid,
      isRead: false,
    },
  };
}

/** Document racine `notifications` lu par `onCreateNotification` (push) ; le client en tire `metadata.route`. */
export function pushOf(to: string, n: Notif) {
  return {
    sendToIds: [to],
    title: n.doc.title,
    body: n.doc.body,
    type: n.doc.type,
    toTopic: false,
    topic: "",
    metadata: { route: n.doc.route, notificationId: n.id },
  };
}

/** Un `create` sur un document qui existe déjà (gRPC ALREADY_EXISTS) : l'idempotence, pas une erreur. */
export function isAlreadyExists(e: unknown): boolean {
  const code = (e as { code?: unknown } | null)?.code;
  return code === 6 || code === "already-exists";
}
