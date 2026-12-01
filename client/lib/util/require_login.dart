import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:wineshare/util/post_actions.dart';

/// `true` si connecté. Sinon affiche le mur p.36 et navigue vers l'auth ; renvoie `false`.
Future<bool> requireLogin(BuildContext context) async {
  if (currentAuthUid() != null) return true;
  final choice = await showWsLoginWall(
    context,
    title: 'app.login-wall.title'.tr(),
    message: 'app.login-wall.message'.tr(),
    createLabel: 'app.login-wall.create'.tr(),
    loginLabel: 'app.login-wall.login'.tr(),
    laterLabel: 'app.login-wall.later'.tr(),
  );
  if (!context.mounted) return false;
  switch (choice) {
    case WsLoginWallChoice.createAccount:
      context.router.root.pushNamed('/auth/create-account');
    case WsLoginWallChoice.login:
      context.router.root.pushNamed('/auth/login');
    case WsLoginWallChoice.later:
      break;
  }
  return false;
}
