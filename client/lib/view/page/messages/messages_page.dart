import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/view/page/messages/conversations_tab.dart';
import 'package:wineshare/view/page/messages/network_tab.dart';
import 'package:wineshare/view/page/messages/new_message_sheet.dart';
import 'package:wineshare/view/widget/guest_wall.dart';

/// Messagerie, page poussée depuis l'icône de message du profil (spec réseau §3.5) : « Conversations » (p-071, p-018, p-076) et « Mon réseau »
/// (p-072 à p-077). Champ de recherche focalisé = mode recherche : en-tête et onglets masqués (p-018, p-077).
class MessagesPage extends HookConsumerWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myUidProvider);
    final tab = useState(0);
    final networkSubTab = useState(0);
    final focus = useFocusNode();
    final focused = useListenable(focus).hasFocus;
    final conversationsSearch = useTextEditingController();
    final conversationsQuery = useState('');
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    if (me == null) return Scaffold(backgroundColor: WsColor.background, body: GuestWall(title: 'app.tabs.messages'.tr(), showBack: true));

    void selectTab(int i) {
      focus.unfocus();
      tab.value = i;
    }

    return Scaffold(
      backgroundColor: WsColor.background,
      body: SafeArea(
        child: Column(children: [
          if (!focused) ...[
            sh(12),
            WsPageHeader(
              title: 'app.messages.title'.tr(),
              titleStyle: WsText.feedTitle,
              onBack: () => context.router.pop(),
              action: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(WsGlyphs.edit, color: WsColor.navy),
                onPressed: () => showNewMessageSheet(context, ref, onGoNetwork: () {
                  networkSubTab.value = 0; // Mon réseau › Amis, même si la pilule était sur Invitations
                  selectTab(1);
                  // Après selectTab (qui défocalise) et la fermeture de la feuille : le champ de Mon réseau existe alors.
                  WidgetsBinding.instance.addPostFrameCallback((_) => focus.requestFocus());
                }),
              ),
            ),
            sh(12),
            Padding(
              padding: hPad,
              child: WsSectionTabs(
                labels: ['app.messages.tabs.conversations'.tr(), 'app.messages.tabs.network'.tr()],
                index: tab.value,
                onChanged: selectTab,
                style: WsSectionTabsStyle.profile,
              ),
            ),
          ],
          Expanded(
            child: tab.value == 0
                ? Column(children: [
                    sh(12),
                    Padding(
                      padding: hPad,
                      child: SearchRow(
                        controller: conversationsSearch,
                        focus: focus,
                        hint: 'app.messages.search-hint'.tr(),
                        onChanged: (v) => conversationsQuery.value = v,
                      ),
                    ),
                    sh(4),
                    Expanded(child: ConversationsTab(query: conversationsQuery.value)),
                  ])
                : NetworkTab(focus: focus, subTab: networkSubTab),
          ),
        ]),
      ),
    );
  }
}
