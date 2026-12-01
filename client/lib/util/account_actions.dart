import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:kosmos_auth/kosmos_auth.dart';
import 'package:skeleton/controller/user_controller.dart';
import 'package:wineshare/config/skeleton_config.dart';

abstract class AccountActions {
  static Future<void> logout(BuildContext context, WidgetRef ref) async {
    // Routeur capturé avant les await : la redirection ne dépend plus de `context.mounted` de la cellule.
    final root = context.router.root;
    final users = ref.read(userProvider);
    EasyLoading.show(status: 'utils.loading'.tr());
    await UserController.logoutUser(context, ref, false);
    EasyLoading.dismiss();
    users.clear(); // logoutUser vide sans notifier (`clear(false)`) : myUidProvider gardait l'uid, Messages restait « connecté »
    resetToShell(root);
  }

  /// Modale p.39. Retourne true si l'utilisateur confirme.
  static Future<bool> confirmDeleteAccount(BuildContext context) => showWsConfirmDialog(
        context,
        icon: WsGlyphs.trash,
        title: 'app.settings.delete.question'.tr(),
        message: 'app.settings.delete.message'.tr(),
        confirmLabel: 'app.settings.delete.confirm'.tr(),
        cancelLabel: 'utils.cancel'.tr(),
        destructive: true,
      );

  /// Même flux que SettingsPage du skeleton (privé là-bas) : cloud function deleteAccount → logout → shell.
  static Future<void> deleteAccount(BuildContext context, WidgetRef ref) async {
    if (!await confirmDeleteAccount(context) || !context.mounted) return;
    final root = context.router.root; // même raison que logout
    final users = ref.read(userProvider);
    EasyLoading.show(status: 'utils.loading'.tr());
    final rep = await KosmosAuth.deleteAccount(FirebaseAuth.instance.currentUser!.uid, region: kCloudRegion);
    // Toujours déconnecter localement, même si le contexte a disparu (logoutUser garde lui-même `context.mounted`).
    // ignore: use_build_context_synchronously
    await UserController.logoutUser(context, ref, true, true);
    EasyLoading.dismiss();
    // Overlay app (pas de toast : le navigator du profil est disposé par backToShell).
    rep.fold((l) => EasyLoading.showError(l), (_) => null);
    users.clear(); // même raison que logout
    resetToShell(root);
  }
}
