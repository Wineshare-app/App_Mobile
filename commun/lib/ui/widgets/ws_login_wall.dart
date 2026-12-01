import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

enum WsLoginWallChoice { createAccount, login, later }

/// Contenu du mur p.36 (cadenas, titre, texte, 2 boutons, « Plus tard »).
class WsLoginWallCard extends StatelessWidget {
  final String title, message, createLabel, loginLabel, laterLabel;
  final ValueChanged<WsLoginWallChoice> onChoice;
  const WsLoginWallCard({super.key, required this.title, required this.message, required this.createLabel, required this.loginLabel, required this.laterLabel, required this.onChoice});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(formatWidth(20), formatHeight(24), formatWidth(20), formatHeight(16)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: formatWidth(56), height: formatWidth(56), decoration: const BoxDecoration(color: WsColor.surfaceMuted, shape: BoxShape.circle), child: Icon(WsGlyphs.lock, color: WsColor.primary, size: formatWidth(26))),
          sh(16),
          Text(title, style: WsText.display(22), textAlign: TextAlign.center),
          sh(10),
          Text(message, style: WsText.bodySecondary, textAlign: TextAlign.center),
          sh(24),
          Button(text: createLabel, themeName: UiThemeKeys.buttonPrimary, height: formatHeight(WsDimens.buttonHeight), onTap: () => onChoice(WsLoginWallChoice.createAccount)),
          sh(12),
          Button(text: loginLabel, themeName: UiThemeKeys.buttonSecondary, height: formatHeight(WsDimens.buttonHeight), onTap: () => onChoice(WsLoginWallChoice.login)),
          sh(12),
          InkWell(onTap: () => onChoice(WsLoginWallChoice.later), child: Padding(padding: EdgeInsets.all(formatWidth(8)), child: Text(laterLabel, style: WsText.bodySecondary))),
        ]),
      );
}

Future<WsLoginWallChoice> showWsLoginWall(BuildContext context, {required String title, required String message, required String createLabel, required String loginLabel, required String laterLabel}) async {
  final choice = await showDialog<WsLoginWallChoice>(
    context: context,
    barrierColor: WsColor.overlay,
    builder: (ctx) => Dialog(
      backgroundColor: WsColor.background,
      insetPadding: EdgeInsets.symmetric(horizontal: formatWidth(28)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(24))),
      child: WsLoginWallCard(title: title, message: message, createLabel: createLabel, loginLabel: loginLabel, laterLabel: laterLabel, onChoice: (c) => Navigator.of(ctx).pop(c)),
    ),
  );
  return choice ?? WsLoginWallChoice.later;
}
