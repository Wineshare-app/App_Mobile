import { onMessagePublished } from "firebase-functions/v2/pubsub";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { onBudgetAlertHandler } from "./billing/on_budget_alert";
import { onDocumentCreated, onDocumentDeleted, onDocumentUpdated, onDocumentWritten } from "firebase-functions/v2/firestore";
import { ALGOLIA_SECRET_PARAMS, ASC_SECRET_PARAMS, MAILER_SECRET_PARAMS, MUX_SECRET_PARAMS } from "../config/secrets";
import { documentCreatedAdapter, documentDeletedAdapter, documentUpdatedAdapter, documentWrittenAdapter, scheduleAdapter } from "../runtime/v2";

/** Start Skeleton Part */
/** Skeleton : Configuraiton  */
export const onUpdateAppConfig = onDocumentUpdated("app_config/{id}", documentUpdatedAdapter("triggers/app_config/on_update_app_config"));

/** Skeleton : Notification  */
export const onCreateNotification = onDocumentCreated("notifications/{notificationId}", documentCreatedAdapter("triggers/notification/on_create_notification"));

/** Skeleton : Report  */
export const onCreateReport = onDocumentCreated({ document: "reports/{reportId}", secrets: MAILER_SECRET_PARAMS }, documentCreatedAdapter("triggers/report/on_create_report"));

/** Skeleton : User  */
export const onCreateUser = onDocumentCreated({ document: "users/{userId}", secrets: MAILER_SECRET_PARAMS }, documentCreatedAdapter("triggers/user/on_create_user"));
// `secrets: []` explicite : sans lui, le CLI Firebase ne retire pas les anciennes liaisons (STRIPE_*) d'une fonction redéployée sans secret.
export const onDeleteUser = onDocumentDeleted({ document: "users/{userId}", secrets: [] }, documentDeletedAdapter("triggers/user/on_delete_user"));
/** End Skeleton Part */

/** Skeleton : Budget — coupe-circuit facturation (retour Spark si dépassement) */
export const onBudgetAlert = onMessagePublished("budget-alerts", onBudgetAlertHandler);

/** « Récupérer mon établissement » : à la validation d'un dossier KYB qui porte une demande, la fiche demandée est rattachée au pro (si elle n'a toujours pas de propriétaire). `retry` : une panne passagère ne doit pas laisser un pro validé sans sa fiche. */
export const onUpdateKybClaim = onDocumentUpdated({ document: "kyb/{uid}", retry: true }, documentUpdatedAdapter("triggers/kyb/on_update_kyb_claim"));

/** Back-office : un e-mail part vers l'adresse de contact quand un pro soumet (ou resoumet après refus) son dossier KYB, pour qu'un administrateur aille le valider. Pas de retry : un envoi perdu ne doit pas rejouer le passage en PENDING, déjà écrit par le pro. */
export const onSubmitKyb = onDocumentWritten({ document: "kyb/{uid}", secrets: MAILER_SECRET_PARAMS }, documentWrittenAdapter("triggers/kyb/on_submit_kyb"));

/** Premium : une fiche créée après l'achat de son propriétaire hérite de l'abonnement (le webhook ne touche que les fiches existantes). */
export const onCreateEstablishmentPremium = onDocumentCreated("establishments/{id}", documentCreatedAdapter("triggers/premium/on_create_establishment_premium"));

/** Chat : modération des messages texte par l'API Google Cloud Natural Language (remplace Perspective, spec modération des messages). Pas de retry : un message non noté reste tel quel. */
export const onCreateMessageModeration = onDocumentCreated("tchat/{tchatId}/messages/{messageId}", documentCreatedAdapter("triggers/moderation/on_create_message"));

/** Statistiques pro (p-109) : compteurs establishments/{id}/stats/* */
export const onCreateLike = onDocumentCreated("users/{userId}/likes/{postId}", documentCreatedAdapter("triggers/stats/on_create_like"));
export const onCreateCommentary = onDocumentCreated("posts/{postId}/commentary/{commentaryId}", documentCreatedAdapter("triggers/stats/on_create_commentary"));

/** Notifications internes (spec notifications internes) : users/{uid}/notifications/{id}, écrites par le serveur seul */
export const onCreateLikeNotification = onDocumentCreated("users/{userId}/likes/{postId}", documentCreatedAdapter("triggers/notifications/on_create_like_notification"));
export const onCreateCommentNotification = onDocumentCreated("posts/{postId}/commentary/{commentaryId}", documentCreatedAdapter("triggers/notifications/on_create_comment_notification"));
export const onWriteFriendshipNotification = onDocumentWritten("friendships/{pairId}", documentWrittenAdapter("triggers/notifications/on_write_friendship_notification"));
// Pas de retry : comme onCreateCommentNotification, un échec perd la notification sans toucher à la publication ; `posts/{postId}` coexiste avec onCreatePostVisit et onCreatePostReward.
export const onCreatePostNotification = onDocumentCreated("posts/{postId}", documentCreatedAdapter("triggers/notifications/on_create_post_notification"));

/** Notifications du 21/10 (spec notifications manquantes) : partage, nouvelle publication aux abonnés, rappel d'évènement à 24 h */
// Pas de retry, comme onCreatePostNotification : un échec perd la notification, jamais la publication ni le partage.
// Inscription à un évènement → notification du pro organisateur. Pas de retry, comme les autres notifications.
export const onCreateReservationNotification = onDocumentCreated("users/{userId}/reservations/{eventId}", documentCreatedAdapter("triggers/notifications/on_create_reservation_notification"));
export const onCreateShareNotification = onDocumentCreated("posts/{postId}/shares/{userId}", documentCreatedAdapter("triggers/notifications/on_create_share_notification"));
export const onCreateFollowerNotification = onDocumentCreated("users/{userId}/followers/{followerUid}", documentCreatedAdapter("triggers/notifications/on_create_follower_notification"));
export const onCreatePostFollowersNotification = onDocumentCreated("posts/{postId}", documentCreatedAdapter("triggers/notifications/on_create_post_followers_notification"));
// Toutes les heures, en europe-west1 (Cloud Scheduler y est déjà actif). Fenêtre de 23 à 25 h, id idempotent : voir event_reminders.ts.
export const eventReminders = onSchedule({ schedule: "every 60 minutes", region: "europe-west1" }, scheduleAdapter("triggers/events/event_reminders"));

/** Back-office : téléchargements des applications (Google Play, App Store), chaque jour à 6 h (Paris), écrits dans app_stats/downloads. */
export const syncStoreDownloads = onSchedule({ schedule: "every day 06:00", timeZone: "Europe/Paris", region: "europe-west1", secrets: ASC_SECRET_PARAMS, timeoutSeconds: 300 }, scheduleAdapter("triggers/stats/sync_store_downloads"));

/** Commentaires : compteur replyCount et entrées de notification d'un commentaire supprimé (spec commentaires modifier/supprimer) */
// retry: true — sûr car `uncount` ne décrémente qu'une fois par commentaire et le retrait des entrées est sans effet s'il est rejoué.
export const onDeleteCommentary = onDocumentDeleted({ document: "posts/{postId}/commentary/{commentaryId}", retry: true }, documentDeletedAdapter("triggers/comments/on_delete_commentary"));

/** Évènements pro : notification des inscrits et recrédit des points (spec cycle de vie §2) */
// retry: true — sûr car refundAndRemove est idempotente ; un échec partiel (transaction épuisée, timeout,
// index COLLECTION_GROUP encore en construction) est rejoué au lieu de perdre les remboursements restants.
export const onDeleteEvent = onDocumentDeleted({ document: "events/{eventId}", retry: true }, documentDeletedAdapter("triggers/events/on_delete_event"));
export const onUpdateEvent = onDocumentUpdated("events/{eventId}", documentUpdatedAdapter("triggers/events/on_update_event"));

/** Quota gratuit : 3 évènements et 3 promotions par fiche non Premium, le document en trop est supprimé (spec Avantages Premium) */
// retry: true — sûr car un document déjà supprimé n'est plus jugé ; sans retry, un échec laisserait passer un 4e document.
export const onCreateEventQuota = onDocumentCreated({ document: "events/{eventId}", retry: true }, documentCreatedAdapter("triggers/quota/on_create_limited_content"));
export const onCreatePromotionQuota = onDocumentCreated({ document: "promotions/{promoId}", retry: true }, documentCreatedAdapter("triggers/quota/on_create_limited_content"));

/** Profil : XP des badges (spec profil v2 §3) */
export const onCreatePostVisit = onDocumentCreated("posts/{postId}", documentCreatedAdapter("triggers/profile/on_create_post_visit"));
export const onWriteUserBadges = onDocumentWritten("users/{userId}", documentWrittenAdapter("triggers/profile/on_write_user_badges"));

/** Points VIP : +10 par dégustation publiée (jalons et parrainage : dans onWriteUserBadges). Barème provisoire : rewards/rewards.ts */
export const onCreatePostReward = onDocumentCreated("posts/{postId}", documentCreatedAdapter("triggers/profile/on_create_post_reward"));

/** Note de l'établissement (`rating`, `reviewsCount`) : moyenne des notes de toutes ses publications, écrite par le serveur seul. */
// retry: true — sûr car recalcul complet et idempotent.
export const onWritePostRating = onDocumentWritten({ document: "posts/{postId}", retry: true }, documentWrittenAdapter("triggers/reviews/on_write_post_rating"));

/** Recherche Algolia (spec Algolia) : index wineshare_establishments / wineshare_wines / wineshare_users, clé d'administration en secret */
// Pas de retry : une écriture d'index perdue se rattrape par `npm run algolia:reindex`. L'enregistrement envoyé vient de la
// relecture du document, pas de l'évènement : un évènement en retard ou rejoué ne ressuscite ni compte supprimé ni fiche masquée.
// `users/{id}` coexiste avec onCreateUser, onDeleteUser et onWriteUserBadges : chaque fonction reçoit son propre évènement.
export const onWriteEstablishmentSearch = onDocumentWritten({ document: "establishments/{id}", secrets: ALGOLIA_SECRET_PARAMS }, documentWrittenAdapter("triggers/search/on_write_establishment_search"));
export const onWriteWineSearch = onDocumentWritten({ document: "wines/{id}", secrets: ALGOLIA_SECRET_PARAMS }, documentWrittenAdapter("triggers/search/on_write_wine_search"));
export const onWriteUserSearch = onDocumentWritten({ document: "users/{id}", secrets: ALGOLIA_SECRET_PARAMS }, documentWrittenAdapter("triggers/search/on_write_user_search"));

/** Vidéo Mux (spec vidéo Mux) : asset créé à partir de la vidéo Storage d'un nouveau post ; le webhook `muxWebhook` écrit ensuite `hlsUrl` */
// retry: true — sûr car la vidéo est réclamée dans le document avant l'appel Mux (une livraison double ou un rejeu ne crée pas de second asset) ; seule une erreur passagère (429, 5xx, réseau) est relancée.
export const onCreatePostVideo = onDocumentCreated({ document: "posts/{postId}", secrets: MUX_SECRET_PARAMS, retry: true }, documentCreatedAdapter("triggers/mux/on_create_post_video"));
