import 'package:easy_localization/easy_localization.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Une conversation de l'onglet Messages, vue par un compte (copie de l'app pro, spec réseau §3.4 ;
/// à remonter dans commun quand il sera dégelé).
class Conversation {
  final String id;

  /// Uid du correspondant ; vide si la conversation n'en a pas (la ligne affiche « Utilisateur »).
  final String otherUid;
  final MessageModel? lastMessage;
  final DateTime? sentAt;

  /// Dernier message pas encore vu par le compte (`lastMessageSeenBy`).
  final bool unread;

  const Conversation({required this.id, required this.otherUid, this.lastMessage, this.sentAt, this.unread = false});

  factory Conversation.from(TchatModel t, String myUid) => Conversation(
        id: t.id ?? '',
        otherUid: t.participants.firstWhere((p) => p != myUid, orElse: () => ''),
        lastMessage: t.lastMessage,
        sentAt: t.lastMessageSentAt,
        unread: !t.lastMessageSeenBy.contains(myUid),
      );
}

/// Aperçu d'une ligne : le texte, « Photo » (média ou GIF sans légende) ou « Message vocal ».
String lastMessagePreview(MessageModel? m) {
  if (m == null) return '';
  final content = m.content?.trim() ?? '';
  return switch (m.messageType) {
    'audio' => 'app.messages.preview.audio'.tr(),
    'media' || 'gif' => content.isNotEmpty ? content : 'app.messages.preview.photo'.tr(),
    _ => content,
  };
}

/// Les conversations avec un compte que j'ai bloqué sont masquées (comme dans le reste du réseau).
List<Conversation> visibleConversations(List<Conversation> list, Set<String> blocked) =>
    [for (final c in list) if (!blocked.contains(c.otherUid)) c];

/// Conversations à lister. Le filtre du package (`tchatList`) cherche un message `sendAt <= maintenant`
/// à l'horloge du téléphone : un appareil en retard juge « futur » le premier message d'une
/// conversation neuve, qui n'entre jamais dans la liste avant un redémarrage. On part donc de `allTchat`
/// (tous les tchats, sans filtre) complété du cache du package ([cached], seule source avant le premier
/// instantané), et on filtre nous-mêmes : un-à-un, ouvert, avec un dernier message, non effacé par moi depuis
/// ce message (même règle que le package). Plus récentes en tête ; horodatage serveur en attente = la plus récente.
List<TchatModel> conversationTchats({required Iterable<TchatModel> cached, required Map<String, TchatModel> all, required String me}) {
  final byId = {for (final t in cached) if (t.id != null) t.id!: t, ...all};
  bool deletedByMe(TchatModel t) {
    final at = t.lastMessageSentAt;
    if (at == null) return false;
    return (t.deletedBy ?? const <TchatDeletedStatus>[]).any((d) => d.userId == me && d.deletedAt != null && !d.deletedAt!.isBefore(at));
  }

  final far = DateTime(9999);
  return [
    for (final t in byId.values)
      if (t.id != null && !t.isGroup && t.type != TchatType.group && !t.closed && t.lastMessage != null && !deletedByMe(t)) t,
  ]..sort((a, b) => (b.lastMessageSentAt ?? far).compareTo(a.lastMessageSentAt ?? far));
}
