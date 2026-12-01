import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:skeleton/skeleton.dart';

/// Le skeleton fait défiler Paramètres et ses sous-pages sous la barre d'état (iOS) : on les pose dans une zone protégée
/// (ticket 11). `removePadding` évite de doubler la marge haute que le skeleton ajoute lui-même.
class WsSafeTop extends StatelessWidget {
  final Widget child;
  const WsSafeTop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: WsColor.background,
        child: SafeArea(bottom: false, child: MediaQuery.removePadding(context: context, removeTop: true, child: child)),
      );
}

class WsSettingsPage extends StatelessWidget {
  const WsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => const WsSafeTop(child: SettingsPage());
}

class WsSubNodePage extends StatelessWidget {
  final String parentCelluleTag;
  const WsSubNodePage({super.key, @PathParam('nodeTag') required this.parentCelluleTag});

  @override
  Widget build(BuildContext context) => WsSafeTop(child: SubNodePage(parentCelluleTag: parentCelluleTag));
}
