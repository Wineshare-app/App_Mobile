import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';
import 'package:wineshare/view/page/messages/network_tab.dart';

final _now = DateTime.now();

/// Moi = `me`. Amis : marc (3 j), julie (1 j). Envoyées : sam (2 j → « Renvoyer »), tom (5 h → ✕). Reçue : rita.
final _friendships = [
  Friendship(id: 'marc_me', from: 'me', to: 'marc', accepted: true, acceptedAt: _now.subtract(const Duration(days: 3))),
  Friendship(id: 'julie_me', from: 'julie', to: 'me', accepted: true, acceptedAt: _now.subtract(const Duration(days: 1))),
  Friendship(id: 'me_sam', from: 'me', to: 'sam', sentAt: _now.subtract(const Duration(days: 2))),
  Friendship(id: 'me_tom', from: 'me', to: 'tom', sentAt: _now.subtract(const Duration(hours: 5))),
  Friendship(id: 'me_rita', from: 'rita', to: 'me', sentAt: _now.subtract(const Duration(hours: 2))),
];

const _names = {
  'marc': ('Marc', 'Dubois', 'marc_d'),
  'julie': ('Julie', 'Petit', 'julie.p'),
  'sam': ('Sam', 'Martin', null),
  'tom': ('Tom', 'Roy', null),
  'rita': ('Rita', 'Moreau', null),
  'lea': ('Léa', 'Martin', 'lea.m'),
  'lucas': ('Lucas', 'Martin', 'lucas.m'),
};

PublicProfile _profile(String uid) {
  final (first, last, pseudo) = _names[uid]!;
  return PublicProfile(id: uid, firstname: first, lastname: last, pseudo: pseudo);
}

Future<FocusNode> _pump(WidgetTester tester, {List<String> results = const ['lea', 'lucas', 'sam', 'rita', 'marc'], Stream<List<Friendship>>? friendships, FriendRepository? friends}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final focus = FocusNode();
  addTearDown(focus.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      // `userProvider` (core) exige GetIt ; lu par NetworkActions pour le prénom des pushs.
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      myUidProvider.overrideWithValue('me'),
      friendRepositoryProvider.overrideWithValue(friends ?? FriendRepository(FakeFirebaseFirestore())),
      blockedIdsProvider.overrideWithValue(const {}),
      friendshipsProvider.overrideWith((ref) => friendships ?? Stream.value(_friendships)),
      networkProfileProvider.overrideWith((ref, uid) => Stream.value(_profile(uid))),
      userSearchProvider.overrideWith((ref, query) async => [for (final uid in results) _profile(uid)]),
      mutualFriendsProvider.overrideWith((ref, uid) async => uid == 'marc' ? 3 : 0),
    ],
    child: MaterialApp(home: Scaffold(body: NetworkTab(focus: focus, subTab: ValueNotifier(0)))),
  ));
  await tester.pumpAndSettle();
  return focus;
}

Future<void> _search(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 350)); // anti-rebond de la recherche
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('Amis : lignes, compteur et menu ⋯ à 3 entrées', (tester) async {
    await _pump(tester);

    expect(find.text('2 amis'), findsOneWidget);
    expect(find.text('Julie Petit'), findsOneWidget);
    expect(find.text('@marc_d'), findsOneWidget);
    // Plus récent en tête : Julie (1 j) avant Marc (3 j).
    expect(tester.getTopLeft(find.text('Julie Petit')).dy, lessThan(tester.getTopLeft(find.text('Marc Dubois')).dy));

    await tester.tap(find.byIcon(WsGlyphs.moreVertical).first);
    await tester.pumpAndSettle();
    expect(find.text('Retirer du réseau'), findsOneWidget);
    expect(find.text('Bloquer'), findsOneWidget);
    expect(find.text('Signaler'), findsOneWidget);
  });

  testWidgets('Amis + recherche : un geste par statut, amis en commun', (tester) async {
    await _pump(tester);
    await _search(tester, 'Ma');

    expect(find.text('Ajouter'), findsNWidgets(2)); // Léa, Lucas
    expect(find.text('En attente'), findsOneWidget); // Sam
    expect(find.text('Accepter'), findsOneWidget); // Rita
    expect(find.byIcon(WsGlyphs.moreVertical), findsOneWidget); // Marc
    expect(find.text('@marc_d · 3 amis en commun'), findsOneWidget);
  });

  testWidgets('recherche sans résultat : « Aucun résultat... »', (tester) async {
    await _pump(tester, results: const []);
    await _search(tester, 'zzz');

    expect(find.text('Aucun résultat...'), findsOneWidget);
  });

  testWidgets('Invitations : Reçues avant Envoyées, Renvoyer après 24 h, ✕ avant', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Invitations'));
    await tester.pumpAndSettle();

    expect(find.text('3 invitations'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Reçues')).dy, lessThan(tester.getTopLeft(find.text('Envoyées · en attente')).dy));
    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.text('Renvoyer'), findsOneWidget); // Sam, 2 j
    expect(find.byIcon(WsGlyphs.close), findsOneWidget); // Tom, 5 h
  });

  testWidgets('Invitations : Refuser une reçue appelle la fonction serveur avec l\'expéditeur', (tester) async {
    final declined = <String>[];
    await _pump(tester, friends: FriendRepository(FakeFirebaseFirestore(), (uid) async => declined.add(uid)));
    await tester.tap(find.text('Invitations'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Refuser'));
    await tester.pumpAndSettle();

    expect(declined, hasLength(1));
    expect(declined.single, isNot('me'));
  });

  testWidgets('Invitations + recherche : 2 cases cochées → « Envoyer 2 invitations »', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('Invitations'));
    await tester.pumpAndSettle();
    await _search(tester, 'Mart');

    expect(find.byType(Checkbox), findsNWidgets(2)); // Léa, Lucas : sans relation
    await tester.tap(find.byType(Checkbox).at(0));
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pump();

    expect(find.text('Envoyer 2 invitations'), findsOneWidget);
  });

  _moreTests();
}

void _moreTests() {
  testWidgets('menu ⋯ ouvert depuis la recherche : le prénom figure dans la confirmation', (tester) async {
    await _pump(tester);
    await _search(tester, 'Ma');

    await tester.tap(find.byIcon(WsGlyphs.moreVertical));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retirer du réseau'));
    await tester.pumpAndSettle();

    expect(find.text('Retirer Marc de votre réseau ?'), findsOneWidget);
  });

  testWidgets('flux des relations en erreur : « Chargement impossible », sans exception', (tester) async {
    await _pump(tester, friendships: Stream.error(StateError('permission refusée')));

    expect(tester.takeException(), isNull);
    expect(find.text('Chargement impossible'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Invitations'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Chargement impossible'), findsOneWidget);
  });

  testWidgets('un seul tap sur le champ : mode recherche ET clavier ouvert (le champ garde son focus)', (tester) async {
    final focus = await _pump(tester);

    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(find.text('Invitations'), findsNothing); // mode recherche
    expect(focus.hasFocus, isTrue);
    expect(tester.testTextInput.hasAnyClients, isTrue);
  });

  testWidgets('mode recherche : le focus masque la pilule Amis / Invitations', (tester) async {
    final focus = await _pump(tester);

    focus.requestFocus();
    await tester.pumpAndSettle();
    expect(find.text('Invitations'), findsNothing);
    expect(find.text('OK'), findsOneWidget);
  });
}
