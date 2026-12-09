import { onCall } from "firebase-functions/v2/https";
import { MAILER_SECRET_PARAMS, STRIPE_SECRET_PARAMS } from "../config/secrets";
import { callableAdapter } from "../runtime/v2";
import { denyAll, isAdminCaller, ownerCallableAdapter, ownsEmailAccount, ownsUid } from "../runtime/owner_guard";
import { limitCallable } from "../runtime/rate_limit";

// Limite de débit (runtime/rate_limit.ts) sur CHAQUE appelable, comptée avant le garde et le handler : par défaut 10 appels par minute
// et par uid, ou par adresse IP si l'appelant n'est pas connecté (cible de la checklist sécurité). Tout autre plafond est justifié
// au-dessus de sa valeur. Une nouvelle appelable s'enveloppe de `limitCallable` comme les autres.
// Une appelable ouverte sans connexion ne porte PAS de plafond par uid (`{ ip }` seul) : elle est comptée par adresse IP même pour un
// appelant connecté, sinon chaque compte jetable créé à la volée lui apporterait un compteur neuf.

/** Start Skeleton Part */
/// Kosmos-Auth ///
// 30 par IP : appelées avant la connexion, depuis des réseaux partagés (bar, Wi-Fi d'établissement) où une seule adresse porte
// tous les clients ; une inscription en consomme une de chaque, « mot de passe oublié » et les connexions Google, Apple et téléphone une.
export const emailIsAlreadyUsed = onCall(limitCallable("emailIsAlreadyUsed", callableAdapter("callables/auth/email_is_already_used"), { ip: 30 }));
export const phoneIsAlreadyUsed = onCall(limitCallable("phoneIsAlreadyUsed", callableAdapter("callables/auth/phone_is_already_used"), { ip: 30 }));

// Réservé au titulaire : le handler envoie l'e-mail de vérification du compte `uid` de la charge utile, sans regarder qui appelle.
// Le seul appel réel (fin d'inscription) est fait connecté, avec son propre uid.
export const sendEmailVerification = onCall({ secrets: MAILER_SECRET_PARAMS }, limitCallable("sendEmailVerification", ownerCallableAdapter("callables/auth/send_email_verification", ownsUid)));
// 10 par IP seulement : appelée avant la connexion, et chaque appel envoie un e-mail au compte dont l'adresse est dans la charge utile.
export const sendResetPassword = onCall({ secrets: MAILER_SECRET_PARAMS }, limitCallable("sendResetPassword", callableAdapter("callables/auth/send_reset_password"), { ip: 10 }));
// Réservés au titulaire : leurs handlers lisent l'identité dans la charge utile (changeEmail = prise de contrôle de compte, deleteAccount = suppression d'autrui).
export const changeEmail = onCall(limitCallable("changeEmail", ownerCallableAdapter("callables/auth/change_email", ownsEmailAccount)));

// Fermé à tous, comme addNotification : aucune app ne l'appelle, et son handler n'envoie aucun e-mail — il génère, pour le compte
// `uid` de la charge utile, un lien qui remplace son adresse par `newEmail` et l'écrit au journal. À recréer avec un garde titulaire
// et un envoi réel si le changement d'adresse par lien est un jour voulu, plutôt que de le rouvrir.
export const sendChangeEmail = onCall(limitCallable("sendChangeEmail", ownerCallableAdapter("callables/auth/send_change_email", denyAll)));
export const deleteAccount = onCall(limitCallable("deleteAccount", ownerCallableAdapter("callables/auth/delete_account", ownsUid)));

/// Kosmos-Notification ///
// Fermé à tous : aucune app ne l'appelle, et son handler écrit texte et destinataires libres (hameçonnage, spam). À recréer avec une liste blanche de destinataires et de types si un usage apparaît, plutôt que de le rouvrir.
export const addNotification = onCall(limitCallable("addNotification", ownerCallableAdapter("callables/notifications/add_notification", denyAll)));

/// Statistiques pro (p-109) ///
// 30 par uid, 60 par IP : jusqu'à 2 appels par fiche ouverte (vue de la fiche + vue de son offre), une navigation rapide en fait une
// vingtaine par minute ; les invités comptent et partagent l'adresse d'un même réseau. À 10, les vues seraient sous-comptées sans bruit.
// Ouverte sans connexion, elle garde pourtant son plafond par uid : par IP seule, les vues d'un établissement dont tous les clients
// partagent le Wi-Fi seraient sous-comptées. Des comptes jetables multiplient donc encore ce plafond (N comptes = N × 30 par minute) :
// c'est App Check, une fois exigé côté serveur, qui fermera ce point.
export const recordStat = onCall(limitCallable("recordStat", callableAdapter("callables/stats/record_stat"), { uid: 30, ip: 60 }));

/// Réseau : refuser une demande d'ami (la callable vérifie que l'appelant en est le destinataire) ///
// 30 par uid : vider une pile de demandes fait un appel par refus, 10 à 15 par minute. L'appel exige une connexion : le plafond IP reste à 10.
export const declineFriendRequest = onCall(limitCallable("declineFriendRequest", callableAdapter("callables/notifications/decline_friend_request"), { uid: 30, ip: 10 }));

/// Évènements : se désinscrire (données { eventId }, réponse { ok: true }) ///
export const leaveEvent = onCall(limitCallable("leaveEvent", callableAdapter("callables/events/leave_event")));

/// Back-office : créer le compte d'un professionnel pour sa fiche, ou lui renvoyer son invitation (réservé aux administrateurs, claim `admin` strictement `true`) ///
// Envoie l'e-mail d'accès (adresse + lien pour choisir son mot de passe) : elle monte donc les secrets du mailer.
export const createProAccount = onCall({ secrets: MAILER_SECRET_PARAMS }, limitCallable("createProAccount", ownerCallableAdapter("callables/admin/create_pro_account", isAdminCaller, "Action réservée aux administrateurs.")));

/// Back-office : supprimer un compte ou un établissement avec leurs données (administrateurs seulement) ///
export const adminDeleteAccount = onCall({ timeoutSeconds: 300 }, limitCallable("adminDeleteAccount", ownerCallableAdapter("callables/admin/delete_account_admin", isAdminCaller, "Action réservée aux administrateurs.")));
export const adminDeleteEstablishment = onCall({ timeoutSeconds: 300 }, limitCallable("adminDeleteEstablishment", ownerCallableAdapter("callables/admin/delete_establishment_admin", isAdminCaller, "Action réservée aux administrateurs.")));

/// Abonnement Premium, souscrit sur le site (réponse { url }) ///
export const createCheckoutSession = onCall({ secrets: STRIPE_SECRET_PARAMS }, limitCallable("createCheckoutSession", callableAdapter("callables/billing/create_checkout_session")));
export const createPortalSession = onCall({ secrets: STRIPE_SECRET_PARAMS }, limitCallable("createPortalSession", callableAdapter("callables/billing/create_portal_session")));
