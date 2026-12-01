import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';

/// Écran de succès plein écran, sans barre d'onglets (« Évènement modifié », « Évènement supprimé »
/// fournis le 23/09 ; les quatre autres déduits, spec §4.3). « Terminer » dépile vers la liste.
class ProSuccessPage extends StatelessWidget {
  final String title, message;
  const ProSuccessPage({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding * 1.5)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(WsGlyphs.tickCircle, color: WsColor.primaryFeed, size: formatWidth(26)),
                    sh(10),
                    Text(title, style: WsText.display(24, color: WsColor.navy), textAlign: TextAlign.center),
                    sh(10),
                    Text(message, style: WsText.regular(14, color: WsColor.postDescription), textAlign: TextAlign.center),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), 0, formatWidth(WsDimens.hPadding), formatHeight(22)),
              child: Button(
                text: 'app.events.success.done'.tr(),
                themeName: UiThemeKeys.buttonPrimary,
                onTap: () => context.router.pop(),
                height: formatHeight(WsDimens.publishButtonHeight),
                width: double.infinity,
                decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
                buttonTextStyle: WsText.publishButton,
              ),
            ),
          ]),
        ),
      );
}

/// Route de succès pour une issue du cycle de vie (clés `app.events.success.<key>`).
PageRouteInfo successRoute(String key) =>
    ProSuccessRoute(title: 'app.events.success.$key.title'.tr(), message: 'app.events.success.$key.message'.tr());
