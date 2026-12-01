import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Invité : en-tête et mur de connexion plein écran (onglet Profil, messagerie).
class GuestWall extends StatelessWidget {
  final String title;
  final bool showBack;
  const GuestWall({super.key, required this.title, this.showBack = false});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(children: [
          sh(12),
          WsPageHeader(title: title, showBack: showBack, onBack: () => context.router.pop()),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: WsLoginWallCard(
                  title: 'app.login-wall.title'.tr(),
                  message: 'app.login-wall.message'.tr(),
                  createLabel: 'app.login-wall.create'.tr(),
                  loginLabel: 'app.login-wall.login'.tr(),
                  laterLabel: 'app.login-wall.later'.tr(),
                  onChoice: (choice) {
                    if (choice == WsLoginWallChoice.createAccount) context.router.root.pushNamed('/auth/create-account');
                    if (choice == WsLoginWallChoice.login) context.router.root.pushNamed('/auth/login');
                  },
                ),
              ),
            ),
          ),
        ]),
      );
}
