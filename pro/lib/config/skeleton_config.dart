import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/util/account_actions.dart';
import 'package:wineshare_pro/view/widget/register_title.dart';

/// Les functions WineShare sont déployées en `europe-west9`
/// (WineShare-server/firebase.json + functions/src/index.ts:6).
/// Le template disait `europe-west1` : avec `emailMustBeVerified`,
/// `KosmosAuth.sendEmailVerification` échouait silencieusement (catch → false)
/// et plus personne ne pouvait se connecter.
const String kCloudRegion = "europe-west9";

/// Pas de shell invité côté pro : retour à la connexion, avec le toast « déconnecté » / « compte supprimé »
/// de la page de login. `replaceNamed` sur le routeur RACINE retire la page `app` et sa pile imbriquée
/// (profile › settings) ; `navigateNamed` l'aurait laissée sous la connexion, joignable par « retour ».
void resetToLogin(StackRouter root, {bool deleted = false}) => root.replaceNamed('/auth/login?logout=true&deleteAccount=$deleted');

SkeletonAppConfig initSkeletonAppConfig() {
  return SkeletonAppConfig(
    cloudRegion: kCloudRegion,
    logoPath: "assets/images/app_logo.jpg",
    logoFormat: LogoFormat.png,
    /// Pointe le shell explicitement. `pushAndPopUntil(mainRouteInfo)` des
    /// pages d'auth du package part du routeur courant : seule la route
    /// RACINE (`LoggedUserAppCoreRoute`) est trouvable depuis `/auth`, d'où
    /// le shell passé en enfant plutôt que `const ProShellRoute()` seul.
    mainRouteInfo: const LoggedUserAppCoreRoute(children: [ProShellRoute()]),
    authentificationConfig: SkeletonAuthentificationConfig(
      userType: "pro",
      authTiers:
          Platform.isIOS
              ? const [AuthTiers.apple, AuthTiers.google]
              : const [AuthTiers.google],

      /// `canLoginWithPhone` n'est volontairement PAS déclaré : le défaut `true`
      /// du package donne le champ téléphone + l'OTP (page 2 interne de
      /// CreateAccountPage) montrés par le Figma, sans écrire un seul écran.
      enableLocalAuth: false,
      registerFirst: true,
      loginDefaultRoute: "/auth/login",
      showLogoOnPage: false,

      /// Titre d'inscription du paquet, suivi de l'information sur l'e-mail réservé au compte pro.
      registerPageTitleBuilder: (_, _) => const RegisterTitle(),
      emailMustBeVerified: false,
      sendEmailVerificationIfNotVerified: false,

      /// Étape « Mon établissement » de l'inscription (p-104 / p-105, `EstablishmentOnboardingPage`) : tant que
      /// `profilCompleted` n'est pas vrai, `LoggedUserParent` fait un `replaceNamed` sur la route
      /// `profil-completion` déclarée dans le routeur. Elle vient après la garde KYB (voir `app_router.dart`).
      requireProfilCompletion: true,
      profilCompletionRoutesPerUser: const {"pro": "profil-completion", "default": "profil-completion"},

      /// Connexion = racine de la pile quand on n'est pas connecté : la flèche retour ne mènerait nulle part.
      showBackButton: false,

      /// Spec §7 : un compte non « pro » (app client) est refusé —
      /// toast + signOut, `true` stoppe le flux de connexion, `false` le laisse passer.
      /// Dette Kosmos : dans la branche OTP le package appelle `loginSuccess` sans
      /// `await` ni test du retour (`create_account_page.dart:545-547`) ; non bloquant,
      /// le `userType` est écrit par l'app qui crée le compte.
      loginSuccess: (context) async {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) return false;
        final data =
            (await FirebaseFirestore.instance
                    .collection("users")
                    .doc(uid)
                    .get())
                .data();
        if (data?["userType"] == "pro") return false;
        if (context.mounted) {
          PopupAlert.toast(
            context,
            FToast().init(context),
            title: 'utils.error'.tr(),
            subtitle: 'app.auth.wrong-user-type'.tr(),
          );
        }
        await FirebaseAuth.instance.signOut();
        return true;
      },

      /// « Déconnexion » du menu ⋯ des Paramètres : même flux que la cellule (routeur racine capturé,
      /// `userProvider` notifié, retour à la connexion).
      logoutCallback: AccountActions.logout,
    ),
  );
}
