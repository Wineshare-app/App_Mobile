import 'package:permission_handler/permission_handler.dart';

/// Interrupteur « Notifications push » : core_kosmos renvoie `false` sans rien dire quand l'activation échoue (permission
/// iOS refusée, ou jeton FCM impossible). Permission refusée → renvoi vers les Réglages ; sinon message d'erreur.
Future<bool> switchPush(
  bool newVal, {
  required Future<bool> Function() apply,
  required Future<PermissionStatus> Function() status,
  required Future<void> Function() redirect,
  required void Function() error,
}) async {
  final ok = await apply();
  if (newVal && !ok) {
    final s = await status();
    if (s.isDenied || s.isPermanentlyDenied) {
      await redirect();
    } else {
      error();
    }
  }
  return ok;
}
