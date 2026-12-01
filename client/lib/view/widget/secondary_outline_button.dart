import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Bouton secondaire à contour (« Voir les N vins » de la fiche établissement, « Afficher plus » de l'Explorer).
class SecondaryOutlineButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const SecondaryOutlineButton({super.key, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) => Button(
        text: text,
        themeName: UiThemeKeys.buttonSecondary,
        height: formatHeight(WsDimens.estSecondaryButton),
        decoration: BoxDecoration(border: Border.all(color: WsColor.estSecondaryBorder), borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        buttonTextStyle: WsText.publishButtonSecondary,
        onTap: onTap,
      );
}
