import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_glyphs.dart';
import '../theme/ws_text.dart';

/// Modale de récompense (p-069 / p-070, Figma 477:9768 et 477:9800) : cadeau, titre dont le milieu est en vert,
/// gain en points VIP, encart « Votre solde », bouton unique. Tous les textes viennent de l'appelant.
/// Il n'y a rien à refuser : le bouton et le voile ferment de la même façon.
Future<void> showWsRewardDialog(
  BuildContext context, {
  required String titleLead,
  required String titleAccent,
  required String titleTail,
  required String intro,
  required int points,
  required String pointsLabel,
  required String balanceLabel,
  required String balanceValue,
  required String confirmLabel,
}) =>
    showDialog<void>(
      context: context,
      barrierColor: WsColor.rewardOverlay,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: formatWidth(28)),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: formatWidth(WsDimens.rewardCardWidth)),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: formatWidth(20), vertical: formatHeight(24)),
              decoration: BoxDecoration(
                color: WsColor.feedBackground,
                borderRadius: BorderRadius.circular(r(WsDimens.rewardCardRadius)),
                boxShadow: [
                  BoxShadow(color: WsColor.badgeGold, offset: Offset(0, formatHeight(4)), blurRadius: 12),
                  BoxShadow(color: WsColor.rewardCardShadow, offset: Offset(0, formatHeight(4)), blurRadius: 16),
                ],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: formatWidth(WsDimens.rewardIconCircle), height: formatWidth(WsDimens.rewardIconCircle),
                  decoration: const BoxDecoration(color: WsColor.rewardIconBg, shape: BoxShape.circle),
                  child: Icon(WsGlyphs.gift, color: WsColor.badgeGold, size: formatWidth(WsDimens.rewardGiftIcon)),
                ),
                sh(14),
                Text.rich(
                  TextSpan(style: WsText.rewardTitle, children: [
                    TextSpan(text: titleLead),
                    TextSpan(text: titleAccent, style: WsText.rewardTitleAccent),
                    TextSpan(text: titleTail),
                  ]),
                  textAlign: TextAlign.center,
                ),
                sh(14),
                Text(intro, style: WsText.rewardIntro, textAlign: TextAlign.center),
                sh(8),
                // Réductible : un gain à 4 chiffres ou un libellé plus long ne doit pas déborder de la carte.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Text('+$points', style: WsText.rewardAmount),
                    sw(4),
                    Icon(WsGlyphs.crown, color: WsColor.badgeGold, size: formatWidth(WsDimens.rewardCrownIcon)),
                    sw(4),
                    Text(pointsLabel, style: WsText.rewardUnit),
                  ]),
                ),
                sh(14),
                Container(
                  height: formatHeight(WsDimens.dialogExtraHeight),
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.rewardBalancePadding)),
                  decoration: BoxDecoration(
                    color: WsColor.postSurface,
                    borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
                    border: Border.all(color: WsColor.formCardBorder),
                  ),
                  child: Row(children: [
                    Text(balanceLabel, style: WsText.rewardBalanceLabel),
                    sw(8),
                    Expanded(child: Text(balanceValue, style: WsText.rewardBalanceValue, textAlign: TextAlign.right, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                ),
                sh(14 + 4),
                Button(
                  text: confirmLabel,
                  themeName: UiThemeKeys.buttonPrimary,
                  height: formatHeight(WsDimens.buttonHeight),
                  width: double.infinity,
                  decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
                  buttonTextStyle: WsText.rewardButton,
                  onTap: () => Navigator.of(ctx).pop(),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
