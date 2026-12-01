import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/util/post_actions.dart';

const _me = {'id': 'me', 'firstname': 'Moi', 'lastname': 'Même'};
const _anna = {'id': 'anna', 'firstname': 'Anna', 'lastname': 'Clark'};
const _post = PostModel(
  id: 'p1',
  authorId: 'anna',
  author: PostAuthor(id: 'anna', firstname: 'Anna', lastname: 'Clark'),
  establishment: PostEstablishment(id: 'e1', name: 'Le Barav'),
);

late FakeFirebaseFirestore _db;

Future<void> _seed() async {
  _db = FakeFirebaseFirestore();
  await _db.collection(FsCollections.posts).doc('p1').set({
    'authorId': 'anna',
    'status': 'published',
    'author': _anna,
    'establishmentId': 'e1',
    'establishment': {'id': 'e1', 'name': 'Le Barav'},
    'replyCount': 2,
  });
  final comments = _db.collection(FsCollections.posts).doc('p1').collection(FsCollections.commentary);
  await comments.doc('mine').set({'sender': _me, 'commentary': 'Mon avis', 'note': 3, 'sendAt': Timestamp.fromDate(DateTime(2026, 1, 1))});
  await comments.doc('anna1').set({'sender': _anna, 'commentary': 'Son avis', 'note': 4, 'sendAt': Timestamp.fromDate(DateTime(2026, 1, 2))});
}

/// Un bouton qui lance [action] avec un `WidgetRef` ; `me` = uid courant (`myUidProvider`, sans FirebaseAuth).
Future<void> _pump(WidgetTester tester, Future<void> Function(BuildContext context, WidgetRef ref) action, {String? uid = 'me', bool toasts = false}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      // `userProvider` (core) exige GetIt, jamais initialisé en test.
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      myUidProvider.overrideWithValue(uid),
      commentRepositoryProvider.overrideWithValue(CommentRepository(_db)),
      feedControllerProvider.overrideWith((ref) => FeedController(PostRepository(_db))),
    ],
    child: MaterialApp(
      builder: toasts ? EasyLoading.init() : null, // l'overlay d'EasyLoading change l'arbre : seulement quand on lit un toast
      home: Scaffold(body: Consumer(builder: (context, ref, _) => TextButton(onPressed: () => action(context, ref), child: const Text('open')))),
    ),
  ));
}

Future<void> _openComments(WidgetTester tester, {String? uid = 'me', bool toasts = false}) async {
  await _pump(tester, (context, ref) => PostActions.openComments(context, ref, _post), uid: uid, toasts: toasts || uid == null);
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>?> _comment(String id) async =>
    (await _db.collection(FsCollections.posts).doc('p1').collection(FsCollections.commentary).doc(id).get()).data();

void main() {
  setUp(() {
    currentAuthUid = () => 'me';
    return _seed();
  });

  testWidgets('uid applicatif présent mais session Firebase nulle (tickets 49, 50) : feuille en mode invité, avion actif champ vide', (tester) async {
    currentAuthUid = () => null;
    await _openComments(tester, toasts: true);
    final send = tester.widget<IconButton>(find.widgetWithIcon(IconButton, WsGlyphs.send));
    expect(send.onPressed, isNotNull);
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pumpAndSettle();
    expect(find.text('app.login-wall.title'), findsOneWidget);
    expect(find.text('app.feed.action-failed'), findsNothing);
  });

  testWidgets('vrai invité (uid nul, session Firebase nulle) : le clic sur l\'avion affiche le mur, pas l\'échec', (tester) async {
    currentAuthUid = () => null;
    await _openComments(tester, uid: null);
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pumpAndSettle();
    expect(find.text('app.login-wall.title'), findsOneWidget);
    expect(find.text('app.feed.action-failed'), findsNothing);
  });

  testWidgets('Firebase connecté mais session de l\'app pas chargée : le clic sur l\'avion affiche l\'échec, jamais rien', (tester) async {
    await _openComments(tester, uid: null);
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pump();
    expect(find.text('app.feed.action-failed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3)); // le minuteur du toast (EasyLoading) ne doit pas survivre au test
  });

  testWidgets('« ⋯ » sur son propre commentaire : jamais « Signaler / Bloquer »', (tester) async {
    var more = true;
    await _pump(tester, (context, ref) async {
      more = await PostActions.moreOnComment(context, ref, _post, const CommentModel(id: 'mine', sender: PostAuthor(id: 'me'), commentary: 'Mon avis'));
    });
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(more, isFalse);
    expect(find.text('app.feed.actions.title'), findsNothing);
    expect(find.text('app.feed.actions.block'), findsNothing);
  });

  testWidgets('Modifier : texte et note enregistrés avec editedAt, le reste et replyCount intacts', (tester) async {
    await _openComments(tester);
    await tester.tap(find.byIcon(WsGlyphs.more).first); // ordre chronologique : le sien d'abord
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.feed.comments.edit'));
    await tester.pumpAndSettle();
    expect(find.text('app.feed.comments.editing'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Mon avis');

    await tester.enterText(find.byType(TextField), 'Mon avis corrigé');
    await tester.tap(find.byIcon(WsGlyphs.send));
    await tester.pumpAndSettle();

    final edited = (await _comment('mine'))!;
    expect(edited['commentary'], 'Mon avis corrigé');
    expect(edited['note'], 3);
    expect(edited['editedAt'], isNotNull);
    expect((edited['sender'] as Map)['id'], 'me');
    expect((await _comment('anna1'))!['commentary'], 'Son avis');
    expect((await _db.collection(FsCollections.posts).doc('p1').get()).data()!['replyCount'], 2);
  });

  testWidgets('Supprimer : confirmation puis suppression du document, replyCount laissé au serveur', (tester) async {
    await _openComments(tester);
    await tester.tap(find.byIcon(WsGlyphs.more).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.feed.comments.delete'));
    await tester.pumpAndSettle();
    expect(find.text('app.feed.comments.delete-title'), findsOneWidget);
    expect(await _comment('mine'), isNotNull); // rien avant la confirmation

    await tester.tap(find.text('app.feed.comments.delete-confirm'));
    await tester.pumpAndSettle();

    expect(await _comment('mine'), isNull);
    expect(await _comment('anna1'), isNotNull);
    expect((await _db.collection(FsCollections.posts).doc('p1').get()).data()!['replyCount'], 2);
    expect(find.text('Mon avis'), findsNothing);
  });

  test('fr-FR : textes des actions sur son commentaire présents', () {
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    final comments = fr['app']['feed']['comments'] as Map<String, dynamic>;
    for (final key in ['edit', 'delete', 'editing', 'delete-title', 'delete-message', 'delete-confirm']) {
      expect(comments[key], isA<String>().having((s) => s.trim(), 'non vide', isNotEmpty), reason: key);
    }
    expect(fr['app']['feed']['actions']['title'], isNotEmpty);
    expect(fr['utils']['cancel'], isNotEmpty);
  });
}
