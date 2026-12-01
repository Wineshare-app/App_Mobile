import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/model/conversation.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';
import 'package:wineshare_pro/view/page/messages/messages_tab_page.dart';
import 'package:wineshare_pro/view/widget/reviews_section.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1', rating: 4.2, reviewsCount: 86);

final _conversations = [
  Conversation(
    id: 'c1_pro1',
    otherUid: 'c1',
    lastMessage: const MessageModel(tchatId: 'c1_pro1', senderId: 'c1', messageType: 'text', content: 'Avez-vous du Margaux ?'),
    sentAt: DateTime.now().subtract(const Duration(minutes: 5)),
    unread: true,
  ),
  Conversation(
    id: 'c2_pro1',
    otherUid: 'c2',
    lastMessage: const MessageModel(tchatId: 'c2_pro1', senderId: 'c2', messageType: 'audio'),
    sentAt: DateTime.now().subtract(const Duration(days: 2)),
  ),
];

Future<void> _pump(WidgetTester tester, {List<Conversation>? conversations}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      conversationsProvider.overrideWith((_) => conversations),
      participantProfileProvider.overrideWith(
        (ref, uid) => Stream.value(PublicProfile(id: uid, firstname: uid == 'c1' ? 'Margot' : 'Hugo', lastname: 'Petit')),
      ),
      myEstablishmentProvider.overrideWith((_) => _est),
      establishmentReviewsProvider.overrideWith((_) => const <PostModel>[]),
      reviewsThisMonthProvider.overrideWith((_) => 0),
      // Pas de Firebase dans ces tests : la synchro du pseudo est un no-op ici.
      chatNameSyncProvider.overrideWithValue((_) => Future.value()),
    ],
    child: const MaterialApp(home: Scaffold(body: MessagesTabPage())),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(_loadFr);

  testWidgets('sous-onglets comptés, lignes avec nom, aperçu et point de non-lu', (tester) async {
    await _pump(tester, conversations: _conversations);

    expect(find.text('Messages privés (2)'), findsOneWidget);
    expect(find.text('Avis clients (86)'), findsOneWidget);
    expect(find.text('Margot Petit'), findsOneWidget);
    expect(find.text('Avez-vous du Margaux ?'), findsOneWidget);
    expect(find.text('Hugo Petit'), findsOneWidget);
    expect(find.text('Message vocal'), findsOneWidget);
    expect(find.byKey(const Key('unread-dot')), findsOneWidget);
    // Aperçu plus foncé pour le non-lu (spec §3.3) : postAction (navy opaque) vs postMeta (navy 65%).
    expect(tester.widget<Text>(find.text('Avez-vous du Margaux ?')).style, equals(WsText.postAction));
    expect(tester.widget<Text>(find.text('Message vocal')).style, equals(WsText.postMeta));
  });

  testWidgets('la recherche filtre par nom, sans accents ni casse', (tester) async {
    await _pump(tester, conversations: _conversations);

    await tester.enterText(find.byType(TextField), 'HUG');
    await tester.pump();

    expect(find.text('Hugo Petit'), findsOneWidget);
    expect(find.text('Margot Petit'), findsNothing);
  });

  testWidgets('aucune conversation : état vide de la spec', (tester) async {
    await _pump(tester, conversations: const []);

    expect(find.text('Aucun message'), findsOneWidget);
    expect(find.text('Vos clients peuvent vous écrire depuis votre fiche.'), findsOneWidget);
  });

  testWidgets('chargement : indicateur', (tester) async {
    await _pump(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('le 2e sous-onglet montre les avis', (tester) async {
    await _pump(tester, conversations: _conversations);

    await tester.tap(find.text('Avis clients (86)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(ReviewsSection), findsOneWidget);
    expect(find.text('Margot Petit'), findsNothing);
  });
}
