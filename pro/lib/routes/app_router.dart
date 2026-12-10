import 'package:auto_route/empty_router_widgets.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:permissionrequest/permissons_package.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare_pro/routes/kyb_guard.dart';
import 'package:wineshare_pro/view/page/maintenance_page.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_page.dart';
import 'package:wineshare_pro/view/page/onboarding/permissions_page.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_onboarding_page.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_preview_page.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_stats_page.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_tab_page.dart';
import 'package:wineshare_pro/view/page/events/event_form_page.dart';
import 'package:wineshare_pro/view/page/events/events_tab_page.dart';
import 'package:wineshare_pro/view/page/events/promotion_form_page.dart';
import 'package:wineshare_pro/view/page/messages/messages_tab_page.dart';
import 'package:wineshare_pro/view/page/notifications/notifications_page.dart';
import 'package:wineshare_pro/view/page/premium_page.dart';
import 'package:wineshare_pro/view/page/profile/user_profile_page.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';
import 'package:wineshare_pro/view/page/report/report_page.dart';
import 'package:wineshare_pro/view/page/settings/blocked_users_page.dart';
import 'package:wineshare_pro/view/page/settings/my_account_page.dart';
import 'package:wineshare_pro/view/page/settings/phone_number_page.dart';
import 'package:wineshare_pro/view/page/settings/safe_settings_pages.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_form_page.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_import_page.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_list_tab_page.dart';
import 'package:wineshare_pro/view/shell/pro_shell_page.dart';

@MaterialAutoRouter(
  replaceInRouteName: 'Page,Route',
  routes: <AutoRoute>[
    AutoRoute(
      path: "app",
      page: LoggedUserAppCorePage,
      initial: true,

      /// Ordre significatif, chaque guard redirige sans résoudre le suivant :
      /// 1. connecté (sinon login) ;
      /// 2. permissions déjà demandées, sinon `permission` ;
      /// 3. dossier KYB `APPROVED`, sinon `kyb` (absent, en attente, refusé ou illisible).
      /// Le téléphone n'est PAS obligatoire ici (plus de `PhoneIsSetGuard`/`set-phone-social`) : un pro et un
      /// particulier doivent pouvoir utiliser le même numéro, et Firebase Auth refuse de le lier à deux comptes
      /// (`linkWithCredential`/`updatePhoneNumber`, contrainte globale au projet, partagé avec l'app `client`).
      /// Le numéro reste modifiable plus tard, en facultatif, depuis Profil > Paramètres > Sécurité (`ChangePhonePage`).
      guards: [IsConnectedGuard, PermissionGuard, KybGuard],
      children: [
        /// Chemin NON VIDE obligatoire : avec `path: ""` le shell préfixe-matche
        /// les `replaceNamed` en dur du skeleton (`"profil-completion"`,
        /// `logged_user_parent.dart:295`) et les ré-avale. Piège auto_route déjà
        /// payé côté client, armé depuis que `requireProfilCompletion` est à `true`.
        ///
        /// 4 onglets seulement : « Paramètres » (5e item de la barre) pousse
        /// `profile/settings` AU-DESSUS du shell (p-098 : flèche retour, pas de
        /// barre d'onglets).
        AutoRoute(
          path: "shell",
          page: ProShellPage,
          initial: true,
          children: [
            /// Onglet imbriqué : p-109 (Statistiques) s'empile SUR le formulaire, barre d'onglets
            /// visible. `EmptyRouterPage` = simple `AutoRouter` ; le formulaire reste la racine.
            AutoRoute(
              path: "establishment",
              name: "EstablishmentTabRouter",
              page: EmptyRouterPage,
              initial: true,
              children: [
                AutoRoute(path: "", page: EstablishmentTabPage, initial: true),
                AutoRoute(path: "stats", page: EstablishmentStatsPage),
              ],
            ),
            AutoRoute(path: "events", page: EventsTabPage),
            AutoRoute(path: "wine-list", page: WineListTabPage),
            AutoRoute(path: "messages", page: MessagesTabPage),
          ],
        ),

        /// profile route from Skeleton Package
        AutoRoute(
          path: "profile",
          page: ProfileParentPage,
          guards: [IsConnectedGuard],
          children: [
            AutoRoute(path: "settings", page: SafeSettingsPage, initial: true),
            AutoRoute(path: "settings/:nodeTag", page: SafeSubNodePage),
            AutoRoute(path: "my-account", page: MyAccountPage),

            /// Security update route
            AutoRoute(path: "security/email", page: ChangeEmailPage),
            AutoRoute(path: "security/password", page: ChangePasswordPage),
            /// Pas `ChangePhonePage` du skeleton (OTP + lien Firebase Auth, partagée avec l'app `client`) :
            /// `PhoneNumberPage`, propre au pro, en facultatif et jamais vérifié (voir le commentaire du guard plus haut).
            AutoRoute(path: "security/phone-number", page: PhoneNumberPage),

            AutoRoute(path: "blocked-users", page: BlockedUsersPage),
          ],
        ),

        /// Messagerie (kosmos_chat) : le package pousse ces chemins EN DUR (`app/tchat/$id`,
        /// `app/tchat/$id/picker`), ils doivent rester enfants de `app`. Même schéma que GMC-client.
        AutoRoute(path: "tchat/:tchatId", page: TchatMessagePage),
        // `MediaPreviewerSpecialPage`, pas `MediaPreviewerTchatPage` (vue seule, sans bouton d'envoi) :
        // c'est la seule page atteinte après une prise photo/vidéo (revue finale, C2).
        AutoRoute(path: "tchat/:tchatId/picker", page: MediaPreviewerSpecialPage),
      ],
    ),

    /// Auth Route
    AutoRoute(
      path: "/auth",
      page: AuthParentPage,
      guards: [IsNotConnectedGuard],
      children: [
        AutoRoute(path: "login", page: LoginPage, initial: true),
        AutoRoute(path: "login-with-phone", page: PhoneLoginPage),
        AutoRoute(path: "create-account", page: CreateAccountPage),

        /// Mobile : `login_page.dart:496-502` ouvre un bottom sheet et ne pousse
        /// "/auth/reset-password" que `if (kIsWeb)`. Déclarée pour ne pas laisser
        /// le nom en dur sans cible.
        AutoRoute(path: "reset-password", page: ResetPasswordPage),
      ],
    ),

    /// Cibles des `replaceNamed` en dur des packages — racine, sans slash initial
    /// et sans guard (chacun des deux guards ci-dessus n'agit que connecté,
    /// un `IsConnectedGuard` ici créerait une boucle).
    AutoRoute(path: "permission", page: PermissionsPage),

    /// Vérification KYB : cible de `KybGuard`, racine et SANS garde (comme `permission`) — elle est précisément
    /// l'endroit où l'on attend d'être `APPROVED`, un garde ici bouclerait.
    AutoRoute(path: "kyb", page: KybPage),

    /// Inscription du pro, étape « Mon établissement » (p-104 / p-105) : cible du `replaceNamed("profil-completion")` du
    /// squelette, racine, connecté uniquement. Atteinte après la garde KYB (les règles interdisent d'écrire la fiche avant
    /// l'approbation du dossier) ; un pro qui a déjà une fiche la traverse sans la voir.
    AutoRoute(path: "profil-completion", page: EstablishmentOnboardingPage, guards: [IsConnectedGuard]),

    /// Aperçu « vue côté client » (p-096) : racine PLEIN ÉCRAN, hors du shell — la maquette
    /// n'a pas de barre d'onglets. Aucun paramètre : l'écran relit la fiche du compte, donc ce
    /// qui est EN BASE, jamais le brouillon du formulaire.
    AutoRoute(path: "establishment-preview", page: EstablishmentPreviewPage),

    /// Profil d'un particulier en lecture seule, ouvert depuis le chat (R14) : racine, hors du shell.
    AutoRoute(path: "user/:uid", page: UserProfilePage),

    /// Notifications internes : plein écran, ouvert par la cloche de l'onglet Établissement, connecté uniquement.
    AutoRoute(path: "notifications", page: NotificationsPage, guards: [IsConnectedGuard]),

    /// Formulaire évènement (p-086 création / p-087 modification) : plein écran, sans barre d'onglets.
    AutoRoute(path: "event-form", page: EventFormPage),

    /// Formulaire promotion (p-089 / p-090 création, p-108 modification) : plein écran, sans barre d'onglets.
    AutoRoute(path: "promotion-form", page: PromotionFormPage),

    /// Écrans de succès des évènements et des promotions : plein écran, sans barre d'onglets.
    AutoRoute(path: "pro-success", page: ProSuccessPage),

    /// Formulaire vin (p-082 ajout, modification) : plein écran, sans barre d'onglets.
    AutoRoute(path: "wine-form", page: WineFormPage),

    /// Import CSV de la carte : plein écran, ouvert de l'en-tête de l'onglet « Carte ».
    AutoRoute(path: "wine-import", page: WineImportPage),

    /// « Passez Premium » (p-097) : plein écran, ouvert des Paramètres, des bandeaux de quota et de
    /// « Abonnement requis ».
    AutoRoute(path: "premium", page: PremiumPage),

    /// Signalement d'un avis (package_signalement) : plein écran, sans barre d'onglets.
    AutoRoute(path: "report", page: ReportPage),

    /// App Legal Route
    AutoRoute(path: "legal-information/:info", page: LegalInformationPage),

    /// Maintenance (coupe-circuit budget — flag app_config/metadata.maintenance)
    AutoRoute(path: "/maintenance", page: MaintenancePage),

    /// Utils route
    RedirectRoute(path: '*', redirectTo: '/'),
  ],
)
class $AppRouter {
  $AppRouter();
}
