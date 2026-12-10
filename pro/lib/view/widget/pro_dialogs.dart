import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/view/page/premium_page.dart';

/// Modales des évènements et des promotions (p-084, p-085, p-091, p-092, p-106, p-107), textes
/// COMPLETS : le serveur notifie et recrédite (spec cycle de vie §1), la promesse est tenue.
/// `true` = l'utilisateur a confirmé.

Future<bool> confirmEditEvent(BuildContext context) => _confirm(context, 'edit-event', WsGlyphs.pencil, 'app.events.dialogs.edit');
Future<bool> confirmDeleteEvent(BuildContext context) => _confirm(context, 'delete-event', WsGlyphs.trash, 'app.events.delete', destructive: true);
Future<bool> confirmEditPromotion(BuildContext context) => _confirm(context, 'edit-promotion', WsGlyphs.pencil, 'app.events.dialogs.edit');
Future<bool> confirmDeletePromotion(BuildContext context) => _confirm(context, 'delete-promotion', WsGlyphs.trash, 'app.events.delete', destructive: true);

Future<bool> _confirm(BuildContext context, String key, IconData icon, String confirmKey, {bool destructive = false}) => showWsConfirmDialog(
      context,
      icon: icon,
      title: 'app.events.dialogs.$key.title'.tr(),
      message: 'app.events.dialogs.$key.message'.tr(),
      confirmLabel: confirmKey.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: destructive,
    );

/// Suppression d'un vin de la carte (aucune maquette : motif des suppressions p-084 / p-106).
Future<bool> confirmDeleteWine(BuildContext context) => showWsConfirmDialog(
      context,
      icon: WsGlyphs.trash,
      title: 'app.wines.dialogs.delete.title'.tr(),
      message: 'app.wines.dialogs.delete.message'.tr(),
      confirmLabel: 'app.events.delete'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );

/// p-095, reprise pour les deux formulaires : mêmes textes que la fiche établissement.
Future<bool> confirmLeaveForm(BuildContext context) => showWsConfirmDialog(
      context,
      icon: WsGlyphs.warningCircle, // p-095 : « ! » cerclé
      title: 'app.establishment.leave.title'.tr(),
      message: 'app.establishment.leave.message'.tr(),
      confirmLabel: 'utils.continue'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );

/// « Abonnement requis » (p-091 / p-092) : couronne dorée, offre en gras doré, boutons empilés.
/// « Voir l'offre Premium » ouvre p-097.
/// [messageKey], une clé de traduction, remplace le motif évènements / promotions (galerie, réponse aux avis) : [events]
/// est alors ignoré. Le message finit par « passer à l'abonnement » ; le nom de l'offre est ajouté en gras.
Future<void> showPremiumRequired(BuildContext context, {bool events = true, String? messageKey}) async {
  final message = (messageKey ?? (events ? 'app.events.premium.events' : 'app.events.premium.promotions')).tr();
  final seeOffer = await showDialog<bool>(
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
            width: formatWidth(56),
            height: formatWidth(56),
            decoration: const BoxDecoration(color: WsColor.vipLight, shape: BoxShape.circle),
            child: Icon(WsGlyphs.crown, color: WsColor.vip, size: formatWidth(26)),
          ),
          sh(16),
          Text('app.events.premium.title'.tr(), style: WsText.display(20), textAlign: TextAlign.center),
          sh(8),
          Text.rich(
            TextSpan(style: WsText.bodySecondary, children: [
              TextSpan(text: '$message '),
              TextSpan(text: 'app.events.premium.plan'.tr(), style: WsText.bold(13, color: WsColor.badgeGold)),
              const TextSpan(text: '.'),
            ]),
            textAlign: TextAlign.center,
          ),
          sh(24),
          Button(
            text: 'app.events.premium.see-offer'.tr(),
            themeName: UiThemeKeys.buttonPrimary,
            onTap: () => Navigator.of(ctx).pop(true),
            height: formatHeight(48),
            width: double.infinity,
          ),
          sh(12),
          Button(
            text: 'utils.cancel'.tr(),
            themeName: UiThemeKeys.buttonSecondary,
            onTap: () => Navigator.of(ctx).pop(false),
            height: formatHeight(48),
            width: double.infinity,
          ),
        ]),
      ),
    ),
  );
  if (seeOffer == true && context.mounted) openPremium(context);
}
