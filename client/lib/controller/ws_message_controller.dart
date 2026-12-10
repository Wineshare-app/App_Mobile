import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/controller/message_controller.dart'; // pas réexporté par kosmos_chat.dart
import 'package:kosmos_chat/backend/provider/tchat_user_data.dart'; // idem
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/util/chat_actions.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// Uid du correspondant dont on ouvre le profil (R14), ou null : groupe, pas de correspondant,
/// correspondant pas encore chargé, ou supprimé (l'en-tête affiche alors « utilisateur supprimé »).
String? profileUidToOpen(TchatModel tchat, String? me, SocialUser? Function(String uid) userById) {
  if (me == null || tchat.isGroup) return null;
  final uid = tchat.participants.firstWhere((p) => p != me, orElse: () => '');
  final user = uid.isEmpty ? null : userById(uid);
  if (user == null || ((user.pseudo ?? '').isEmpty && user.firstname.isEmpty)) return null;
  return uid;
}

/// Contrôleur des messages (R14) : le nom et la photo de l'en-tête ouvrent le profil du correspondant.
class WsMessageController extends MessageController {
  const WsMessageController();

  @override
  void onTchatNameClick(BuildContext context, TchatModel tchat, [List<SocialUser>? tchatUsers]) {
    if (tchat.isGroup) return super.onTchatNameClick(context, tchat, tchatUsers);
    _openProfile(context, tchat);
  }

  @override
  void onTchatPhotoClick(BuildContext context, TchatModel tchat, [List<SocialUser>? tchatUsers]) {
    if (tchat.isGroup) return super.onTchatPhotoClick(context, tchat, tchatUsers);
    _openProfile(context, tchat);
  }

  // Le profil gère seul la bascule vers la fiche établissement.
  // Le profil s'ouvre par-dessus la conversation : on le note pour que « Contacter » y revienne au lieu d'en empiler une autre.
  Future<void> _openProfile(BuildContext context, TchatModel tchat) async {
    final users = ProviderScope.containerOf(context).read(tchatUserListProvider);
    final uid = profileUidToOpen(tchat, FirebaseAuth.instance.currentUser?.uid, users.getById);
    if (uid == null) return;
    // Le profil d'un gérant bascule seul sur sa fiche : « Contacter » n'y existe pas, la note est sans effet.
    ChatActions.profileFromChat = uid;
    await context.router.root.push(UserProfileRoute(uid: uid));
    if (ChatActions.profileFromChat == uid) ChatActions.profileFromChat = null; // profil refermé : plus rien dessous à retrouver
  }
}
