import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/util/account_actions.dart';

const String kCloudRegion = "europe-west9";

/// Ramène l'utilisateur sur le shell invité (utilisé par back login, logout, suppression).
void backToShell(BuildContext context) => resetToShell(context.router.root);

/// `navigateNamed` descend dans les routeurs imbriqués et retire les pages au-dessus (profile › settings compris) ;
/// `replaceAll([app])` réutilisait la page `app` avec sa pile imbriquée : déconnecté mais resté sur les Paramètres.
/// Même chemin que la barre d'onglets du profil.
void resetToShell(StackRouter root) => root.navigateNamed('app/shell/home');

SkeletonAppConfig initSkeletonAppConfig() {
  return SkeletonAppConfig(
    cloudRegion: kCloudRegion,
    logoPath: "assets/images/login_app_logo.jpg",
    logoFormat: LogoFormat.png,
    mainRouteInfo: const MaybeLoggedUserAppCoreRoute(),
    authentificationConfig: SkeletonAuthentificationConfig(
      userType: "client",
      authTiers: Platform.isIOS ? const [AuthTiers.apple, AuthTiers.google] : const [AuthTiers.google],
      canLoginWithPhone: true,
      enableLocalAuth: false,
      registerFirst: true, // affiche « Vous avez déjà un compte ? Connexion » en haut de l'inscription (p. inscription)
      loginDefaultRoute: "/auth/login",
      showLogoOnPage: false,
      emailMustBeVerified: false,
      sendEmailVerificationIfNotVerified: false,
      requireProfilCompletion: true,
      profilCompletionRoutesPerUser: const {"client": "profil-completion", "default": "profil-completion"},
      onBackLoginPage: (context) {
        if (context.router.canPop()) {
          context.router.pop();
        } else {
          backToShell(context);
        }
      },
      /// Spec §7.1 : un compte non « client » (app pro) est refusé — toast + signOut, `true` stoppe le flux de connexion.
      loginSuccess: (context) async {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) return false;
        final data = (await FirebaseFirestore.instance.collection("users").doc(uid).get()).data();
        if (data?["userType"] == "client") return false;
        if (context.mounted) {
          PopupAlert.toast(context, FToast().init(context), title: 'utils.error'.tr(), subtitle: 'app.auth.wrong-user-type'.tr());
        }
        await FirebaseAuth.instance.signOut();
        return true;
      },
      logoutCallback: AccountActions.logout, // vide aussi userProvider (le « ⋯ » des Paramètres)
    ),
  );
}
