import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import '../theme/ws_color.dart';
import '../theme/ws_dimens.dart';
import '../theme/ws_text.dart';

/// Modale de confirmation (p.38, p.39, p.54, p.56) : pastille icône, titre, texte, [extra], Annuler / Confirmer.
/// Abandon (voile, retour) = refus : c'est la bonne lecture pour une confirmation.
Future<bool> showWsConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
  Widget? extra,
}) async =>
    await showWsChoiceDialog(context, icon: icon, title: title, message: message, confirmLabel: confirmLabel, cancelLabel: cancelLabel, destructive: destructive, extra: extra) ?? false;

/// Même modale, mais l'abandon renvoie `null` au lieu de `false` : à utiliser quand les deux
/// boutons sont deux choix (« Mail » / « Téléphone ») et non un refus et un accord.
/// [extraLabel] / [onExtra] : troisième bouton plein sous la rangée ; il ferme la modale (résultat `null`) puis appelle [onExtra].
Future<bool?> showWsChoiceDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
  Widget? extra,
  String? extraLabel,
  VoidCallback? onExtra,
}) async {
  final accent = destructive ? WsColor.danger : WsColor.primary;
  return showDialog<bool>(
    context: context,
    barrierColor: WsColor.overlay,
    builder: (ctx) => Dialog(
      backgroundColor: WsColor.surface,
      insetPadding: EdgeInsets.symmetric(horizontal: formatWidth(28)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(r(24))),
      child: Padding(
        padding: EdgeInsets.fromLTRB(formatWidth(24), formatHeight(28), formatWidth(24), formatHeight(24)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: formatWidth(56), height: formatWidth(56),
            decoration: BoxDecoration(color: destructive ? WsColor.dangerLight : WsColor.primaryLight, shape: BoxShape.circle),
            child: Icon(icon, color: accent, size: formatWidth(26)),
          ),
          sh(16),
          Text(title, style: WsText.display(20), textAlign: TextAlign.center),
          sh(8),
          Text(message, style: WsText.bodySecondary, textAlign: TextAlign.center),
          if (extra != null) ...[sh(16), extra],
          sh(24),
          Row(children: [
            if (cancelLabel != null) ...[
              Expanded(child: Button(text: cancelLabel, themeName: UiThemeKeys.buttonSecondary, onTap: () => Navigator.of(ctx).pop(false), height: formatHeight(48))),
              sw(12),
            ],
            Expanded(
              child: Button(
                text: confirmLabel,
                themeName: UiThemeKeys.buttonPrimary,
                decoration: destructive ? BoxDecoration(color: WsColor.danger, borderRadius: BorderRadius.circular(r(WsDimens.radiusButton))) : null,
                onTap: () => Navigator.of(ctx).pop(true),
                height: formatHeight(48),
              ),
            ),
          ]),
          if (extraLabel != null) ...[
            sh(WsDimens.contactButtonGap),
            Button(text: extraLabel, themeName: UiThemeKeys.buttonPrimary, onTap: () { Navigator.of(ctx).pop(); onExtra?.call(); }, height: formatHeight(48)),
          ],
        ]),
      ),
    ),
  );
}
