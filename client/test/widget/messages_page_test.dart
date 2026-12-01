import 'dart:convert';
import 'dart:io';

import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:commun/commun.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart' show ButtonBack;
import 'package:wineshare/model/conversation.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/view/page/messages/messages_page.dart';
import 'package:wineshare/view/widget/conversation_row.dart';

Future<void> _pump(WidgetTester tester, {String? me = 'me', List<Conversation> conversations = const [], Widget Function(Widget)? wrap}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      // `userProvider` (core) exige GetIt : un UserProvider neutre, l'identité passe par `myUidProvider`.
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      myUidProvider.overrideWithValue(me),
      blockedIdsProvider.overrideWithValue(const {}),
      conversationsProvider.overrideWithValue(conversations),
      chatPeerProvider.overrideWith((ref, uid) async => PublicProfile(id: uid, firstname: uid == 'j' ? 'Julie' : 'Le Barav')),
      friendshipsProvider.overrideWith((ref) => Stream.value(const [])),
    ],
    child: (wrap ?? (w) => w)(const MaterialApp(home: MessagesPage())),
  ));
  await tester.pumpAndSettle();
}

/// Routeur espion : compte les retours (le reste de l'API n'est pas utilisé).
class _SpyRouter implements StackRouter {
  var pops = 0;
  @override
  StackRouter get root => this;
  @override
  Future<bool> pop<T extends Object?>([T? result]) async {
    pops++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('invité : mur de connexion', (tester) async {
    await _pump(tester, me: null);

    expect(find.text('Connectez-vous pour aller plus loin'), findsOneWidget);
    expect(find.text('Conversations'), findsNothing);
  });

  testWidgets('connecté : onglets et état vide des conversations (p-076)', (tester) async {
    await _pump(tester);

    expect(find.text('Conversations'), findsOneWidget);
    expect(find.text('Mon réseau'), findsOneWidget);
    expect(find.text('Aucun message'), findsOneWidget);
  });

  testWidgets('page poussée : flèche retour à la place de l\'avatar, retour = pop, crayon conservé', (tester) async {
    final spy = _SpyRouter();
    await _pump(tester, wrap: (page) => StackRouterScope(controller: spy, stateHash: 0, child: page));

    expect(find.byType(WsAvatar), findsNothing);
    expect(find.byIcon(WsGlyphs.edit), findsOneWidget);
    await tester.tap(find.byType(ButtonBack));
    await tester.pump();

    expect(spy.pops, 1);
  });

  testWidgets('mode recherche : le focus masque en-tête et onglets, « OK » les rend', (tester) async {
    await _pump(tester);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsNothing);
    expect(find.text('Conversations'), findsNothing);
    expect(find.text('OK'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('OK'), findsNothing);
  });

  testWidgets('recherche des conversations sur le nom du correspondant, p-073 si rien', (tester) async {
    await _pump(tester, conversations: const [Conversation(id: 'j_me', otherUid: 'j'), Conversation(id: 'b_me', otherUid: 'b')]);
    expect(find.text('Julie'), findsOneWidget);
    expect(find.text('Le Barav'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'jul');
    await tester.pumpAndSettle();
    expect(find.text('Julie'), findsOneWidget);
    expect(find.text('Le Barav'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat...'), findsOneWidget);
  });

  testWidgets('ligne : le nom n\'est pas coupé quand la place suffit (« Marc Dub… »)', (tester) async {
    // Police Ahem (carrés) : à 500, le nom tient dans toute la place libre mais pas dans la moitié.
    await tester.binding.setSurfaceSize(const Size(500, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
        chatPeerProvider.overrideWith((ref, uid) async => PublicProfile(id: uid, firstname: 'Marc', lastname: 'Dubois')),
      ],
      child: MaterialApp(home: Scaffold(body: ConversationRow(conversation: Conversation(id: 'm_me', otherUid: 'm', sentAt: DateTime.now())))),
    ));
    await tester.pumpAndSettle();

    final name = tester.renderObject<RenderParagraph>(find.text('Marc Dubois'));
    expect(name.didExceedMaxLines, isFalse);
  });

  testWidgets('« Mon réseau » : un seul tap sur la recherche ouvre le mode recherche et le clavier', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Mon réseau'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(find.text('Messages'), findsNothing);
    expect(find.text('OK'), findsOneWidget);
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });

  testWidgets('« Mon réseau » : pilule Amis / Invitations', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('Mon réseau'));
    await tester.pumpAndSettle();

    expect(find.text('Amis'), findsOneWidget);
    expect(find.text('Invitations'), findsOneWidget);
    expect(find.text('Aucun ami pour le moment'), findsOneWidget);
  });

  testWidgets('✎ › « Trouver des amis » : ferme la feuille et donne le focus à la recherche de Mon réseau', (tester) async {
    await _pump(tester);
    await tester.tap(find.byIcon(WsGlyphs.edit));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trouver des amis'));
    await tester.pumpAndSettle();

    expect(find.text('OK'), findsOneWidget); // mode recherche (p-077)
    expect(find.text('Messages'), findsNothing);
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });
}
