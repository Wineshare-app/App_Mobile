import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/provider/message_list.dart'; // pas réexporté par kosmos_chat.dart
import 'package:wineshare/model/conversation.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// Ligne de p-071 (copie de la ligne pro, aperçu sur 2 lignes) : avatar, nom et mini-badges, heure
/// relative, aperçu, point bleu si non lu, chevron. `TchatRowItem` du package n'a pas de badges.
class ConversationRow extends ConsumerWidget {
  final Conversation conversation;
  const ConversationRow({super.key, required this.conversation});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = conversation;
    final profile = c.otherUid.isEmpty ? null : ref.watch(chatPeerProvider(c.otherUid)).valueOrNull;
    final name = (profile?.displayName.isNotEmpty ?? false) ? profile!.displayName : 'app.messages.unknown-user'.tr();
    return InkWell(
      // Chemin du package, depuis le routeur racine (l'onglet vit dans un routeur imbriqué) ; `init`
      // charge les messages et démarre leur écoute, sinon `TchatMessagePage` reste en chargement.
      onTap: () {
        ref.read(messageListProvider).init(c.id);
        context.router.root.pushNamed('app/tchat/${c.id}');
      },
      child: Padding(
        padding: EdgeInsets.only(top: formatHeight(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          GestureDetector(
            key: const Key('conversation-avatar'),
            behavior: HitTestBehavior.opaque,
            // Correspondant supprimé : rien ne s'ouvre (et pas la conversation non plus).
            onTap: () {
              if (profile != null) context.router.root.push(UserProfileRoute(uid: c.otherUid));
            },
            child: WsAvatar(url: profile?.avatarUrl, size: WsDimens.postAvatar),
          ),
          sw(12),
          Expanded(
            child: Container(
              padding: EdgeInsets.only(bottom: formatHeight(12)),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: WsColor.border))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Nom et badges dans un Expanded : un Flexible à côté d'un Spacer (même flex) plafonnait le nom
                // à la moitié de la place libre (« Marc Dub… » alors que l'heure était loin).
                Row(children: [
                  Expanded(
                    child: Row(children: [
                      Flexible(child: Text(name, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (profile != null) ...[sw(6), WsMiniBadges(badgeXp: profile.badgeXp)],
                    ]),
                  ),
                  if (c.sentAt != null) ...[sw(8), Text(relativeTimeFr(c.sentAt!), style: WsText.commentTime)],
                ]),
                sh(2),
                Row(children: [
                  Expanded(
                    child: Text(lastMessagePreview(c.lastMessage), style: c.unread ? WsText.postAction : WsText.postMeta, maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                  sw(8),
                  if (c.unread)
                    Container(
                      key: const Key('unread-dot'),
                      width: formatWidth(8),
                      height: formatWidth(8),
                      decoration: const BoxDecoration(color: WsColor.linkBlue, shape: BoxShape.circle),
                    ),
                  sw(8),
                  Icon(WsGlyphs.chevronRight, size: formatWidth(16), color: WsColor.navy50),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
