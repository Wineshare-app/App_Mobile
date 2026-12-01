import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';
import '../theme/ws_theme_keys.dart';

/// En-tête de page : chevron retour, titre (centré vert p.32 / aligné à gauche p.3), action à droite.
class WsPageHeader extends StatelessWidget {
  final String? title;
  final TextStyle? titleStyle;
  final VoidCallback? onBack;
  final bool showBack;
  final Widget? action;
  final bool centerTitle;
  /// Remplace le chevron retour (ex. avatar 34 px du fil, Figma 477:5406).
  final Widget? leading;

  const WsPageHeader({super.key, this.title, this.titleStyle, this.onBack, this.showBack = true, this.action, this.centerTitle = true, this.leading});

  @override
  Widget build(BuildContext context) {
    final back = leading ?? (showBack ? ButtonBack(themeName: WsThemeKeys.backButton, onTap: onBack) : SizedBox(width: formatWidth(24)));
    if (centerTitle) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
        child: Row(children: [
          back,
          Expanded(child: Center(child: Text(title ?? '', style: titleStyle ?? WsText.subPageTitle, textAlign: TextAlign.center))),
          SizedBox(width: formatWidth(24), child: action),
        ]),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [back, const Spacer(), if (action != null) action!]),
        if (title != null) ...[sh(18), Text(title!, style: titleStyle ?? WsText.pageTitle)],
      ]),
    );
  }
}
