import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:permissionrequest/permissons_package.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Écrans permissions post-inscription : push puis géoloc, puis shell.
/// Copie du client (lib/view/page/onboarding/permissions_page.dart). Entrée : route racine
/// `permission`, poussée par le `PermissionGuard` du package tant que
/// `users/{uid}/metadata/metadata.permissionLaunched != true`.
class PermissionsPage extends ConsumerStatefulWidget {
  const PermissionsPage({super.key});
  @override
  ConsumerState<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends ConsumerState<PermissionsPage> {
  int _step = 0; // 0 = push, 1 = géoloc
  bool _busy = false;

  Future<void> _next() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (_step == 0) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          final authorized = await NotifPermissionController.setPushNotificationPermission(context, ref, true, uid, false);
          await PermissionController.setPushNotifications(authorized);
        }
        if (mounted) setState(() => _step = 1);
      } else {
        try {
          await GeolocController.requestGeoloc(context); // refus toléré : on continue (pas d'écran de repli)
          await PermissionController.setPermissionAsComplete();
        } catch (_) {
          // Demande système ou écriture du flag en échec (hors-ligne, règles Firestore) : on sort quand même.
          // Sans ça l'utilisateur reste bloqué ici, PermissionGuard gardant l'entrée de `app`.
        }
        if (mounted) context.router.replaceNamed("/");
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPush = _step == 0;
    final height = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: WsColor.background,
      body: Column(children: [
        Container(
          height: height * 0.62,
          width: double.infinity,
          decoration: BoxDecoration(color: WsColor.primary, borderRadius: BorderRadius.vertical(bottom: Radius.circular(r(32)))),
          child: SafeArea(
            bottom: false,
            child: Stack(children: [
              if (_step == 1)
                Positioned(
                  left: formatWidth(WsDimens.hPadding),
                  top: formatHeight(8),
                  child: Container(
                    width: formatWidth(40),
                    height: formatWidth(40),
                    decoration: const BoxDecoration(color: WsColor.surfaceMuted, shape: BoxShape.circle),
                    child: ButtonBack(themeName: WsThemeKeys.backButton, onTap: () => setState(() => _step = 0), size: 18),
                  ),
                ),
              Center(
                child: Stack(alignment: Alignment.center, children: [
                  for (final (d, a) in [(220.0, .10), (160.0, .16), (100.0, .24)])
                    Container(width: formatWidth(d), height: formatWidth(d), decoration: BoxDecoration(color: WsColor.white.withValues(alpha: a), shape: BoxShape.circle)),
                  Icon(isPush ? WsGlyphs.notification : WsGlyphs.location, color: WsColor.white, size: formatWidth(44)),
                ]),
              ),
            ]),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
            child: Column(children: [
              sh(28),
              Text(isPush ? 'app.permissions.push.title'.tr() : 'app.permissions.location.title'.tr(), style: WsText.display(24), textAlign: TextAlign.center),
              sh(12),
              Text(isPush ? 'app.permissions.push.message'.tr() : 'app.permissions.location.message'.tr(), style: WsText.bodySecondary, textAlign: TextAlign.center),
              const Spacer(),
              SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.only(bottom: formatHeight(12)),
                  child: Button(text: 'utils.next'.tr(), themeName: UiThemeKeys.buttonPrimary, enabled: !_busy, onTap: _next),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
