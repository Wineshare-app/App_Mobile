import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/util/network_actions.dart';
import 'package:wineshare/view/page/messages/network_lists.dart';
import 'package:wineshare/view/widget/pill_segmented.dart';
import 'package:wineshare/view/widget/search_field.dart';

/// Sous-onglet « Mon réseau » (p-072 à p-077). [focus] est partagé avec `MessagesPage` : champ focalisé =
/// mode recherche (en-tête, onglets et pilule masqués, « OK » à droite du champ). [subTab] (0 Amis,
/// 1 Invitations) appartient à la page : « Trouver des amis » de la feuille ✎ le remet sur Amis.
class NetworkTab extends HookConsumerWidget {
  final FocusNode focus;
  final ValueNotifier<int> subTab;
  const NetworkTab({super.key, required this.focus, required this.subTab});

  static const _k = 'app.messages.network';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useListenable(subTab);
    // Garde le flux des relations ouvert pendant toute la vie de l'onglet : sinon, en mode recherche, plus
    // rien ne l'écoute, il est libéré puis rouvert à chaque requête (amis affichés un instant « Ajouter »).
    ref.watch(friendshipsProvider);
    final controller = useTextEditingController();
    final query = useState('');
    final debounce = useRef<Timer?>(null);
    useEffect(() => () => debounce.value?.cancel(), const []);
    final selected = useState(<String>{});
    final focused = useListenable(focus).hasFocus;
    final hPad = EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

    // Recherche lancée 300 ms après la dernière frappe, à partir de 2 caractères (spec §2.3).
    void onChanged(String v) {
      debounce.value?.cancel();
      debounce.value = Timer(const Duration(milliseconds: 300), () => query.value = v.trim());
    }

    final searching = query.value.length >= 2;
    final invitations = tab.value == 1;

    Future<void> sendSelection() async {
      await NetworkActions.inviteAll(ref, selected.value.toList());
      if (!context.mounted) return; // onglet quitté pendant l'envoi : ses hooks sont libérés
      selected.value = {};
      controller.clear();
      query.value = '';
    }

    return Column(children: [
      // Offstage et non `if` : la liste des enfants garde la même forme, sinon le champ de recherche
      // change de rang au passage en mode recherche, est reconstruit et perd le focus (clavier fermé).
      Offstage(
        offstage: focused,
        child: Padding(
          padding: EdgeInsets.fromLTRB(hPad.left, formatHeight(12), hPad.right, 0),
          child: Row(children: [
            PillSegmented(
              labels: ['$_k.tabs.friends'.tr(), '$_k.tabs.invitations'.tr()],
              activeIndex: tab.value,
              onChanged: (i) => tab.value = i,
            ),
            sw(12),
            Expanded(child: Text(_counter(ref, invitations), style: WsText.postMeta, textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
      ),
      sh(12),
      Padding(padding: hPad, child: SearchRow(controller: controller, focus: focus, hint: '$_k.search-hint'.tr(), onChanged: onChanged)),
      sh(4),
      Expanded(
        child: searching
            ? SearchResults(
                query: query.value,
                multiSelect: invitations,
                selected: selected.value,
                onToggle: (uid) => selected.value = selected.value.contains(uid) ? ({...selected.value}..remove(uid)) : {...selected.value, uid},
              )
            : (invitations ? const InvitationsList() : const FriendsList()),
      ),
      // p-075 montre ce bouton à la place de la tab bar ; posé au-dessus (le shell est partagé).
      if (invitations && selected.value.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(8), formatWidth(WsDimens.hPadding), formatHeight(12)),
          child: Button(
            text: '$_k.send'.plural(selected.value.length),
            themeName: UiThemeKeys.buttonPrimary,
            height: formatHeight(WsDimens.publishButtonHeight),
            width: double.infinity,
            onTap: sendSelection,
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
          ),
        ),
    ]);
  }

  /// « N amis » / « N invitations » (reçues + envoyées) ; vide pendant le chargement.
  String _counter(WidgetRef ref, bool invitations) {
    if (!invitations) {
      final n = ref.watch(friendsProvider).valueOrNull?.length;
      return n == null ? '' : '$_k.friends-count'.plural(n);
    }
    final received = ref.watch(receivedProvider).valueOrNull;
    final sent = ref.watch(sentProvider).valueOrNull;
    return received == null || sent == null ? '' : '$_k.invitations-count'.plural(received.length + sent.length);
  }
}

/// Champ de recherche partagé (`WsSearchField`, tm-explore) + « OK » quand il a le focus (p-018, p-077) :
/// « OK » retire le focus, la recherche reste affichée.
class SearchRow extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focus;
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchRow({super.key, required this.controller, required this.focus, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: focus,
        builder: (context, _) => Row(children: [
          Expanded(child: WsSearchField(controller: controller, hint: hint, focusNode: focus, onChanged: onChanged)),
          if (focus.hasFocus) ...[
            sw(16),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: focus.unfocus,
              child: Text('app.messages.search-ok'.tr(), style: WsText.semiBold(15, color: WsColor.navy)),
            ),
          ],
        ]),
      );
}
