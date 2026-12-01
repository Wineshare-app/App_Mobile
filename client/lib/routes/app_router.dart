import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare/view/page/blog/article_page.dart';
import 'package:wineshare/view/page/blog/blog_page.dart';
import 'package:wineshare/view/page/establishment/establishment_page.dart';
import 'package:wineshare/view/page/establishment/wine_list_page.dart';
import 'package:wineshare/view/page/events/event_page.dart';
import 'package:wineshare/view/page/events/events_page.dart';
import 'package:wineshare/view/page/explore/explore_page.dart';
import 'package:wineshare/view/page/map/map_page.dart';
import 'package:wineshare/view/page/home/home_page.dart';
import 'package:wineshare/view/page/maintenance_page.dart';
import 'package:wineshare/view/page/media/media_viewer_page.dart';
import 'package:wineshare/view/page/messages/messages_page.dart';
import 'package:wineshare/view/page/notifications/notifications_page.dart';
import 'package:wineshare/view/page/onboarding/permissions_page.dart';
import 'package:wineshare/view/page/onboarding/profil_completion_page.dart';
import 'package:wineshare/view/page/onboarding/referral_code_page.dart';
import 'package:wineshare/view/page/post/post_page.dart';
import 'package:wineshare/view/page/profile/profile_tab_page.dart';
import 'package:wineshare/view/page/profile/user_profile_page.dart';
import 'package:wineshare/view/page/promotions/promotion_page.dart';
import 'package:wineshare/view/page/promotions/promotions_page.dart';
import 'package:wineshare/view/page/publish/capture_page.dart';
import 'package:wineshare/view/page/publish/crop_page.dart';
import 'package:wineshare/view/page/publish/publish_form_page.dart';
import 'package:wineshare/view/page/publish/publish_success_page.dart';
import 'package:wineshare/view/page/publish/video_preview_page.dart';
import 'package:wineshare/view/page/report/report_page.dart';
import 'package:wineshare/view/page/settings/blocked_users_page.dart';
import 'package:wineshare/view/page/settings/my_account_page.dart';
import 'package:wineshare/view/page/settings/referral_page.dart';
import 'package:wineshare/view/page/settings/safe_settings_pages.dart';
import 'package:wineshare/view/shell/app_shell_page.dart';

@MaterialAutoRouter(
  replaceInRouteName: 'Page,Route',
  routes: <AutoRoute>[
    AutoRoute(
      path: "app",
      page: MaybeLoggedUserAppCorePage,
      initial: true,
      children: [
        /// Chemin non vide obligatoire : avec `path: ""` le shell préfixe-matche n'importe quel
        /// `replaceNamed("profil-completion")` du skeleton (auto_route 5 résout depuis le router imbriqué).
        AutoRoute(
          path: "shell",
          page: AppShellPage,
          initial: true,
          children: [
            AutoRoute(path: "home", page: HomePage, initial: true),
            AutoRoute(path: "events", page: EventsPage),
            AutoRoute(path: "map", page: MapPage),
            AutoRoute(path: "explore", page: ExplorePage),

            /// « profile » est pris par les Paramètres (`app/profile`) : l'onglet Profil s'appelle `my-profile`.
            AutoRoute(path: "my-profile", page: ProfileTabPage),
          ],
        ),

        /// Profil / paramètres (skeleton + settings package) — connecté uniquement
        AutoRoute(
          path: "profile",
          page: ProfileParentPage,
          guards: [IsConnectedGuard],
          children: [
            AutoRoute(path: "settings", page: WsSettingsPage, initial: true),
            AutoRoute(path: "settings/:nodeTag", page: WsSubNodePage),
            AutoRoute(path: "security/email", page: ChangeEmailPage),
            AutoRoute(path: "security/password", page: ChangePasswordPage),
            AutoRoute(path: "security/phone-number", page: ChangePhonePage),
            AutoRoute(path: "my-account", page: MyAccountPage),
            AutoRoute(path: "blocked-users", page: BlockedUsersPage),
            AutoRoute(path: "referral", page: ReferralPage),
          ],
        ),

        /// Messagerie (kosmos_chat) : le package pousse ces chemins EN DUR (`app/tchat/$id`,
        /// `app/tchat/$id/picker`), ils doivent rester enfants de `app`. Même schéma que GMC-client.
        AutoRoute(path: "tchat/:tchatId", page: TchatMessagePage),
        AutoRoute(path: "tchat/:tchatId/picker", page: MediaPreviewerSpecialPage),
      ],
    ),

    /// Auth (package)
    AutoRoute(
      path: "/auth",
      page: AuthParentPage,
      guards: [IsNotConnectedGuard],
      children: [
        AutoRoute(path: "login", page: LoginPage, initial: true),
        AutoRoute(path: "login-with-phone", page: PhoneLoginPage),
        AutoRoute(path: "create-account", page: CreateAccountPage),
      ],
    ),

    /// Onboarding post-inscription (p.3 profil, p.4 parrainage) + permissions
    AutoRoute(path: "profil-completion", page: ProfilCompletionPage, guards: [IsConnectedGuard]),
    AutoRoute(path: "referral-code", page: ReferralCodePage, guards: [IsConnectedGuard]),
    AutoRoute(path: "permission", page: PermissionsPage),

    /// Feed : signalement (p.22-24) et visionneur plein écran, en racine (sans tab bar)
    AutoRoute(path: "report", page: ReportPage, guards: [IsConnectedGuard]),
    AutoRoute(path: "media", page: MediaViewerPage),

    /// Profil public (brique 3), en racine, lecture invitée
    AutoRoute(path: "user/:uid", page: UserProfilePage),

    /// Messagerie, poussée depuis l'icône de message de son profil (plus un onglet), en racine ; les routes `app/tchat/*` restent enfants de `app`
    AutoRoute(path: "messages", page: MessagesPage),

    /// Mon compte ouvert depuis son profil (« Modifier mon profil ») : en racine, au-dessus du profil, pour que
    /// Enregistrer / retour (`popForced`) y ramènent. Depuis Paramètres, c'est l'enfant `app/profile/my-account`.
    AutoRoute(path: "my-account", page: MyAccountPage, name: "MyAccountRootRoute", guards: [IsConnectedGuard]),

    /// Fiche établissement (U4.5), en racine, lecture invitée
    AutoRoute(path: "establishment/:id", page: EstablishmentPage),

    /// Carte des vins complète d'un établissement (« Voir les N vins »), en racine, lecture invitée
    AutoRoute(path: "establishment/:id/wines", page: WineListPage),

    /// Fiche événement, en racine, lecture invitée
    AutoRoute(path: "event/:id", page: EventPage),

    /// Promotions (Explorer p-045 / p-046), en racine, lecture invitée
    AutoRoute(path: "promotions", page: PromotionsPage),
    AutoRoute(path: "promotion/:id", page: PromotionPage),

    /// Notifications internes (p-010 à p-012), en racine, connecté uniquement (l'invité voit le mur depuis la cloche)
    AutoRoute(path: "notifications", page: NotificationsPage, guards: [IsConnectedGuard]),

    /// Publication seule (cible des notifications), en racine, lecture invitée
    AutoRoute(path: "post/:id", page: PostPage),

    /// Liste du blog (p-029), en racine (ouverte depuis Explorer), lecture invitée
    AutoRoute(path: "blog", page: BlogPage),

    /// Article du blog (p-030), en racine, lecture invitée
    AutoRoute(path: "article/:id", page: ArticlePage),

    /// Publication dégustation (p.25-28), plein écran, connecté uniquement
    AutoRoute(path: "publish/capture", page: CapturePage, guards: [IsConnectedGuard]),
    AutoRoute(path: "publish/crop", page: CropPage, guards: [IsConnectedGuard]),
    AutoRoute(path: "publish/preview", page: VideoPreviewPage, guards: [IsConnectedGuard]),
    AutoRoute(path: "publish/form", page: PublishFormPage, guards: [IsConnectedGuard]),
    AutoRoute(path: "publish/success", page: PublishSuccessPage, guards: [IsConnectedGuard]),

    AutoRoute(path: "legal-information/:info", page: LegalInformationPage),
    AutoRoute(path: "/maintenance", page: MaintenancePage),
    RedirectRoute(path: '*', redirectTo: '/'),
  ],
)
class $AppRouter {
  $AppRouter();
}
