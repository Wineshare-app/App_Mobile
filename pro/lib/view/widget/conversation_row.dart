import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/provider/message_list.dart'; // pas réexporté par kosmos_chat.dart
import 'package:wineshare_pro/model/conversation.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';

/// Ligne de la maquette : avatar, nom et mini-badges, aperçu, heure relative, point bleu si non lu,
/// chevron. `TchatRowItem` du package n'a pas de badges, d'où cette ligne maison.
///
/// [query] filtre sur le nom affiché : la ligne se masque elle-même, son profil n'étant connu qu'ici.
class ConversationRow extends ConsumerWidget {
  final Conversation conversation;
  final String query;
  const ConversationRow({super.key, required this.conversation, this.query = ''});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = conversation;
    final profile = c.otherUid.isEmpty ? null : ref.watch(participantProfileProvider(c.otherUid)).value;
    final name = (profile?.displayName.isNotEmpty ?? false) ? profile!.displayName : 'app.messages.unknown-user'.tr();
    final q = normalize(query.trim());
    if (q.isNotEmpty && !normalize(name).contains(q)) return const SizedBox.shrink();
    return InkWell(
      // Chemin du package (`openTchat`), depuis le routeur racine : l'onglet vit dans un routeur imbriqué.
      // `init` charge la liste des messages et démarre son écoute (`openTchat` du package le fait aussi) :
      // sans lui, `TchatMessagePage` reste sur le shimmer de chargement (revue finale, C1).
      onTap: () {
        ref.read(messageListProvider).init(c.id);
        context.router.root.pushNamed('app/tchat/${c.id}');
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: formatHeight(12)),
        child: Row(children: [
          GestureDetector(
            key: const Key('conversation-avatar'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (profile != null) context.router.root.push(UserProfileRoute(uid: c.otherUid));
            },
            child: WsAvatar(url: profile?.avatarUrl, size: WsDimens.postAvatar),
          ),
          sw(12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Text(name, style: WsText.postName, maxLines: 1, overflow: TextOverflow.ellipsis)),
                if (profile != null) ...[sw(6), WsMiniBadges(badgeXp: profile.badgeXp)],
              ]),
              sh(2),
              Text(
                lastMessagePreview(c.lastMessage),
                style: c.unread ? WsText.postAction : WsText.postMeta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          sw(8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (c.sentAt != null) Text(relativeTimeFr(c.sentAt!), style: WsText.commentTime),
            sh(6),
            if (c.unread)
              Container(
                key: const Key('unread-dot'),
                width: formatWidth(8),
                height: formatWidth(8),
                decoration: const BoxDecoration(color: WsColor.linkBlue, shape: BoxShape.circle),
              ),
          ]),
          sw(8),
          Icon(WsGlyphs.chevronRight, size: formatWidth(16), color: WsColor.navy50),
        ]),
      ),
    );
  }
}
