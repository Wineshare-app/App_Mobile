import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/util/chat_actions.dart';
import 'package:wineshare/view/widget/network_user_row.dart';

/// ✎ « Nouveau message » (CDC « Répertoire + Chat ») : mes amis ; un tap ouvre la conversation.
/// [pageContext] et [pageRef] sont ceux de la page : ceux de la feuille disparaissent à sa fermeture.
Future<void> showNewMessageSheet(BuildContext pageContext, WidgetRef pageRef, {required VoidCallback onGoNetwork}) => showWsBottomSheet(
      pageContext,
      title: 'app.messages.new.title'.tr(),
      child: Consumer(builder: (sheetContext, ref, _) {
        final me = ref.watch(myUidProvider) ?? '';
        final async = ref.watch(friendsProvider);
        if (async.hasError && !async.hasValue) return Text('app.messages.load-error.message'.tr(), style: WsText.postMeta);
        final friends = async.valueOrNull;
        if (friends == null) return const Center(child: CircularProgressIndicator(color: WsColor.primaryFeed));
        if (friends.isEmpty) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('app.messages.new.empty'.tr(), style: WsText.postMeta),
            sh(16),
            Button(
              text: 'app.messages.new.go-network'.tr(),
              themeName: UiThemeKeys.buttonPrimary,
              height: formatHeight(WsDimens.publishButtonHeight),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onGoNetwork();
              },
              decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              buttonTextStyle: WsText.publishButton,
            ),
          ]);
        }
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(sheetContext).size.height * 0.6),
          child: ListView(shrinkWrap: true, children: [
            for (final f in friends)
              NetworkUserRow(
                key: ValueKey(f.id),
                uid: f.other(me),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  ChatActions.open(pageContext, pageRef, f.other(me));
                },
              ),
          ]),
        );
      }),
    );
