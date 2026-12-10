import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:kosmos_chat/backend/provider/message_list.dart'; // pas réexporté par kosmos_chat.dart
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/controller/ws_tchat_controller.dart';
import 'package:wineshare/util/require_login.dart';

/// Ouvre la conversation avec un particulier (spec réseau §3.3) : ✎ « Nouveau message » et
/// « Contacter » du profil (tm-profil). Tout particulier peut écrire à tout autre.
abstract final class ChatActions {
  /// Uid dont le profil est ouvert PAR-DESSUS leur conversation (touche sur l'en-tête du tchat). Tant qu'il l'est, « Contacter » ne
  /// doit pas empiler une seconde conversation : chat → profil → chat → profil… sans fin ; il revient à la conversation déjà dessous.
  static String? profileFromChat;

  static Future<void> open(BuildContext context, WidgetRef ref, String uid) async {
    if (!await requireLogin(context) || !context.mounted) return;
    final me = FirebaseAuth.instance.currentUser!.uid;
    if (me == uid) return;
    if (profileFromChat == uid) {
      profileFromChat = null;
      context.router.root.pop();
      return;
    }
    // Les étapes d'`openOTOchat`, sauf la navigation : le package pousse `app/tchat/{id}` depuis le routeur
    // du `context`, introuvable depuis un onglet du shell (routeur imbriqué) ; on pousse depuis la racine.
    try {
      final tchat = WsTchatController();
      final id = (await tchat.tchatExist(TchatType.oneToOne, userId: me, otherUserId: uid))?.id ??
          await tchat.createTchat(TchatType.oneToOne, userId1: me, userId2: uid);
      if (id == null) throw StateError('conversation non créée');
      ref.read(messageListProvider).init(id);
      if (context.mounted) context.router.root.pushNamed('app/tchat/$id'); // rend la main à l'appelant sans attendre le retour
    } catch (e) {
      debugPrint('conversation avec $uid impossible: $e');
      EasyLoading.showError('app.messages.open-failed'.tr());
    }
  }
}
