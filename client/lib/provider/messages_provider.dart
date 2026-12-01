import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/controller/ws_tchat_controller.dart';
import 'package:wineshare/model/conversation.dart';
import 'package:wineshare/provider/network_provider.dart';

/// Conversations du compte, les plus récentes d'abord, sans celles d'un bloqué ; `null` pendant le chargement
/// (`tchatList == null` : package pas encore initialisé). Source : `tchatListProvider` du package, qui lance
/// aussi l'écoute des statuts « en ligne », mais filtrée par nous depuis `allTchat` (`conversationTchats`).
/// Surchargé dans les tests (le package écoute FirebaseAuth).
final conversationsProvider = Provider.autoDispose<List<Conversation>?>((ref) {
  final uid = ref.watch(myUidProvider);
  if (uid == null) return const [];
  final tchats = ref.watch(tchatListProvider(uid));
  final cached = tchats.tchatList;
  if (cached == null) return null;
  final list = [for (final t in conversationTchats(cached: cached, all: tchats.allTchat, me: uid)) Conversation.from(t, uid)];
  return visibleConversations(list, ref.watch(blockedIdsProvider));
});

/// Correspondant d'une conversation : même source que l'en-tête du fil (`WsTchatController.getUserData`),
/// donc un gérant apparaît sous le nom et le logo de sa fiche. `null` si le document est illisible ou si sa
/// lecture échoue (hors ligne, règles) : la ligne affiche « Utilisateur ».
final chatPeerProvider = FutureProvider.autoDispose.family<PublicProfile?, String>((ref, uid) async {
  try {
    final data = await WsTchatController().getUserData(uid);
    if (data.isEmpty) return null;
    return PublicProfile.fromUser(uid, UserModel<UserAppData>.fromJson(data, (j) => UserAppData.fromJson((j as Map<String, dynamic>?) ?? {})));
  } catch (e) {
    debugPrint('correspondant $uid illisible: $e');
    return null;
  }
});
