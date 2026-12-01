import 'package:flutter/material.dart';
import 'package:skeleton/skeleton.dart';

/// `SettingsPage` et `SubNodePage` du skeleton font défiler toute la page, en-tête compris, sous la barre d'état (iOS) :
/// on les pose dans une zone protégée en haut. `removeTop` évite que le skeleton ajoute en plus l'encoche à son espace de 20.
class _SafeTop extends StatelessWidget {
  const _SafeTop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: MediaQuery.removePadding(context: context, removeTop: true, child: child),
      );
}

class SafeSettingsPage extends StatelessWidget {
  const SafeSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => const _SafeTop(child: SettingsPage());
}

class SafeSubNodePage extends StatelessWidget {
  const SafeSubNodePage({super.key, @PathParam("nodeTag") required this.parentCelluleTag});

  final String parentCelluleTag;

  @override
  Widget build(BuildContext context) => _SafeTop(child: SubNodePage(parentCelluleTag: parentCelluleTag));
}
