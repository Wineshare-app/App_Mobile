import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Contrôleur du chat côté pro : kosmos_chat affiche « Utilisateur supprimé » pour un correspondant sans pseudo ni prénom.
/// `chatUserDataSafe` replie sur nom, pseudo puis « Membre WineShare » ; « supprimé » seulement si son document n'existe pas.
class ProTchatController extends TchatController {
  @override
  Future<Map<String, dynamic>> getUserData(String userId) =>
      chatUserDataSafe(() => super.getUserData(userId), memberLabel: 'app.messages.member'.tr());
}
