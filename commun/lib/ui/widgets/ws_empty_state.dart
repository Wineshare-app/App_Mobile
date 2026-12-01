import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

/// État vide (p.12, p.52, p.73, p.76) : icône contour vert, titre, texte, action optionnelle.
class WsEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  /// Titre sur fond sombre (écran caméra) : le bleu marine par défaut y est illisible.
  final Color? titleColor;
  const WsEmptyState({super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction, this.titleColor});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(40)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: formatWidth(40), color: WsColor.primary),
            sh(16),
            Text(title, style: titleColor == null ? WsText.display(22) : WsText.display(22, color: titleColor!), textAlign: TextAlign.center),
            sh(8),
            Text(message, style: WsText.bodySecondary, textAlign: TextAlign.center),
            if (actionLabel != null) ...[
              sh(24),
              Button(text: actionLabel, onTap: onAction, themeName: UiThemeKeys.buttonPrimary, width: formatWidth(220), height: formatHeight(WsDimens.buttonHeight)),
            ],
          ]),
        ),
      );
}
