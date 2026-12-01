import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/model/conversation.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';
import 'package:wineshare_pro/view/widget/conversation_row.dart';
import 'package:wineshare_pro/view/widget/pro_search_field.dart';
import 'package:wineshare_pro/view/widget/reviews_section.dart';

/// Onglet « Messages » du shell (spec messagerie §3.2) : recherche sur l'onglet actif, puis
/// « Messages privés (n) » (conversations kosmos_chat) et « Avis clients (n) ».
class MessagesTabPage extends ConsumerStatefulWidget {
  const MessagesTabPage({super.key});

  @override
  ConsumerState<MessagesTabPage> createState() => _MessagesTabPageState();
}

class _MessagesTabPageState extends ConsumerState<MessagesTabPage> {
  int _tab = 0;
  String _query = '';

  EdgeInsets get _hPad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

  @override
  void initState() {
    super.initState();
    // Synchronise le pseudo du compte sur le nom de la fiche dès qu'elle est connue, pour que les
    // pushs du package (signés `pseudo ?? firstname`) portent le nom de l'établissement.
    // Jamais bloquant : erreur journalisée, l'onglet reste utilisable.
    ref.listenManual(myEstablishmentProvider, (_, next) {
      final est = next.value;
      if (est == null) return;
      ref.read(chatNameSyncProvider)(est).catchError((e) => debugPrint('synchronisation du pseudo pro impossible: $e'));
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final conversations = ref.watch(conversationsProvider);
    final reviewsCount = ref.watch(myEstablishmentProvider).value?.reviewsCount ?? 0;
    return SafeArea(
      child: Column(children: [
        sh(12),
        Padding(
          padding: _hPad,
          child: Align(alignment: Alignment.centerLeft, child: Text('app.messages.title'.tr(), style: WsText.feedTitle)),
        ),
        sh(12),
        Padding(
          padding: _hPad,
          child: ProSearchField(hint: 'app.messages.search-hint'.tr(), onChanged: (v) => setState(() => _query = v)),
        ),
        sh(12),
        Padding(
          padding: _hPad,
          child: WsSectionTabs(
            labels: [
              'app.messages.tabs.private'.tr(args: ['${conversations?.length ?? 0}']),
              'app.messages.tabs.reviews'.tr(args: ['$reviewsCount']),
            ],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
            style: WsSectionTabsStyle.profile,
          ),
        ),
        Expanded(child: _tab == 0 ? _conversations(conversations) : ReviewsSection(query: _query)),
      ]),
    );
  }

  Widget _conversations(List<Conversation>? list) {
    if (list == null) return const Center(child: CircularProgressIndicator(color: WsColor.primary));
    if (list.isEmpty) {
      return WsEmptyState(icon: WsGlyphs.message, title: 'app.messages.empty.title'.tr(), message: 'app.messages.empty.message'.tr());
    }
    return ListView(
      padding: _hPad,
      children: [for (final c in list) ConversationRow(key: ValueKey(c.id), conversation: c, query: _query)],
    );
  }
}
