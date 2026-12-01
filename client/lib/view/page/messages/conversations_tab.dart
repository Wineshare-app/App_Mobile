import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/model/conversation.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/view/widget/conversation_row.dart';

/// Sous-onglet « Conversations » (p-071, p-018, p-076). Le champ de recherche vit dans `MessagesPage`,
/// l'onglet reçoit la requête et filtre sur le nom du correspondant (sans accents ni casse).
class ConversationsTab extends ConsumerWidget {
  final String query;
  const ConversationsTab({super.key, this.query = ''});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(conversationsProvider);
    if (list == null) return const Center(child: CircularProgressIndicator(color: WsColor.primaryFeed));
    if (list.isEmpty) return WsEmptyState(icon: WsGlyphs.message, title: 'app.messages.empty.title'.tr(), message: 'app.messages.empty.message'.tr());
    final q = normalize(query.trim());
    final visible = q.isEmpty ? list : [for (final c in list) if (_matches(ref, c, q)) c];
    if (visible.isEmpty) return WsEmptyState(icon: WsGlyphs.emojiSad, title: 'app.messages.no-result.title'.tr(), message: 'app.messages.no-result.message'.tr());
    return ListView(
      padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
      children: [for (final c in visible) ConversationRow(key: ValueKey(c.id), conversation: c)],
    );
  }

  /// Un correspondant encore en chargement reste affiché : sinon « Aucun résultat... » passerait un instant.
  bool _matches(WidgetRef ref, Conversation c, String q) {
    if (c.otherUid.isEmpty) return false;
    final peer = ref.watch(chatPeerProvider(c.otherUid));
    if (!peer.hasValue && !peer.hasError) return true;
    return normalize(peer.valueOrNull?.displayName ?? '').contains(q);
  }
}
