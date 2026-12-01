import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:kosmos_auth/kosmos_auth.dart';
import 'package:skeleton/controller/user_controller.dart';
import 'package:wineshare_pro/config/skeleton_config.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';

/// Reprise de `AccountActions` du client (correctif 4f13af7), sans shell invité : retour à la connexion.
abstract class AccountActions {
  /// La saisie de la fiche vit dans un fournisseur qui survit à la session (voir `establishmentFormControllerProvider`) : sans
  /// cet oubli, le compte suivant verrait dans les champs le texte du compte précédent, seul leur état étant remis à zéro.
  static void forgetSession(ProviderContainer container) => container.invalidate(establishmentFormControllerProvider);

  static Future<void> logout(BuildContext context, WidgetRef ref) async {
    // Routeur capturé avant les await : la redirection ne dépend plus de `context.mounted` de la cellule.
    final root = context.router.root;
    final container = ProviderScope.containerOf(context);
    final users = ref.read(userProvider);
    EasyLoading.show(status: 'utils.loading'.tr());
    await UserController.logoutUser(context, ref, false);
    EasyLoading.dismiss();
    users.clear(); // logoutUser vide sans notifier (`clear(false)`) : myUidProvider gardait l'uid
    forgetSession(container);
    resetToLogin(root);
  }

  /// Modale de suppression (même que le client). Retourne true si l'utilisateur confirme.
  static Future<bool> confirmDeleteAccount(BuildContext context) => showWsConfirmDialog(
        context,
        icon: WsGlyphs.trash,
        title: 'app.settings.delete.question'.tr(),
        message: 'app.settings.delete.message'.tr(),
        confirmLabel: 'app.settings.delete.confirm'.tr(),
        cancelLabel: 'utils.cancel'.tr(),
        destructive: true,
      );

  /// Suppression depuis le menu ⋯ du skeleton : le rappel `areYouSureDeleteAccount` ne reçoit que le contexte de SettingsPage
  /// (un ConsumerStatefulElement, donc un WidgetRef). On fait tout le travail ici (confirmation, suppression, vidage, retour à
  /// la connexion) et on renvoie false pour que le skeleton ne refasse rien.
  // Cast du contexte en WidgetRef : le skeleton ne passe que le contexte au rappel.
  static Future<bool> deleteFromMenu(BuildContext context) async {
    await deleteAccount(context, context as WidgetRef);
    return false;
  }

  /// Même flux que SettingsPage du skeleton (privé là-bas) : cloud function deleteAccount → logout → connexion.
  static Future<void> deleteAccount(BuildContext context, WidgetRef ref) async {
    if (!await confirmDeleteAccount(context) || !context.mounted) return;
    final root = context.router.root; // même raison que logout
    final container = ProviderScope.containerOf(context);
    final users = ref.read(userProvider);
    EasyLoading.show(status: 'utils.loading'.tr());
    final rep = await KosmosAuth.deleteAccount(FirebaseAuth.instance.currentUser!.uid, region: kCloudRegion);
    // Toujours déconnecter localement, même si le contexte a disparu (logoutUser garde lui-même `context.mounted`).
    // ignore: use_build_context_synchronously
    await UserController.logoutUser(context, ref, true, true);
    EasyLoading.dismiss();
    rep.fold((l) => EasyLoading.showError(l), (_) => null);
    users.clear(); // même raison que logout
    forgetSession(container);
    resetToLogin(root, deleted: rep.isRight());
  }
}
