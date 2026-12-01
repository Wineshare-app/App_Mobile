import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Nom de thème lu EN DUR par le package (`message_builder.dart`, `message_box.dart`) : aucune
/// constante `*ThemeKeys` ne l'expose.
/// Même thème que l'app pro.
const String kTchatMessageBoxThemeKey = 'message_box';

/// Thème de la barre de saisie : lue en dur par le paquet ; une faute de clé retombe sans bruit sur le défaut.
const String kTchatMessageThemeKey = 'tchat_message_theme';

/// Bulles WineShare (spec messagerie §3.1) : les miennes en vert, celles du correspondant sur fond
/// clair. Seuls fonds et textes changent ; marges, rayons et tailles restent ceux du package.
MessageBoxThemeData wsMessageBoxTheme() => kDefaultMessageBoxThemeData.copyWith(
      meContainerDecoration: kDefaultMessageBoxThemeData.meContainerDecoration?.copyWith(color: WsColor.primary),
      meMessageTextStyle: WsText.body.copyWith(color: WsColor.white),
      meSendAtTextStyle: WsText.caption.copyWith(color: WsColor.white70),
      otherContainerDecoration: kDefaultMessageBoxThemeData.otherContainerDecoration?.copyWith(color: WsColor.surface),
      otherMessageTextStyle: WsText.body,
      otherSendAtTextStyle: WsText.caption,
    );

/// Barre de saisie WineShare (maquettes p-019 / p-102). Seuls les champs lus par la barre changent :
/// en-tête et bulles lisent aussi ce thème et gardent les valeurs du paquet.
TchatMessageThemeData wsTchatMessageTheme() {
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: WsColor.inputBorder));
  return kDefaultTchatMessageTheme.copyWith(
    inputContainerDecoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(r(25)))),
    inputDecoration: kDefaultTchatMessageTheme.inputDecoration!.copyWith(
        fillColor: WsColor.actionSheetBg, hintStyle: WsText.regular(15, color: WsColor.textSecondary),
        border: border, enabledBorder: border, focusedBorder: border, disabledBorder: border),
    inputTextStyle: WsText.regular(15, color: WsColor.navy),
    emojiIconColor: WsColor.textSecondary,
    actionButtonColor: WsColor.primary,
  );
}

/// Micro réduit (26 → 20) et vert ; hauteur 40 pour garder une zone d'appui long confortable.
Widget wsMicIcon(BuildContext context, WidgetRef ref, TchatModel tchat) => SizedBox(
      height: formatHeight(40),
      child: Center(child: SvgPicture.asset('assets/svg/ic_mic.svg', package: 'kosmos_chat', height: formatHeight(20),
          colorFilter: const ColorFilter.mode(WsColor.primary, BlendMode.srcIn))),
    );
