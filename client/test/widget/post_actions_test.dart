import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/util/post_actions.dart';

/// Capture les chemins Storage supprimés (le SDK natif n'est pas disponible en test).
class _FakeStorage extends MediaStorage {
  final deleted = <String>[];
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

/// Storage dont la suppression ne se termine jamais : le post doit quand même quitter le fil et la page se fermer.
class _HangingStorage extends MediaStorage {
  @override
  Future<void> delete(String path) => Completer<void>().future;
}

/// Enregistre les `forget` du fil.
class _SpyFeed extends FeedController {
  final forgotten = <String>[];
  _SpyFeed(super.repo);
  @override
  void forget(String postId) {
    forgotten.add(postId);
    super.forget(postId);
  }
}

late FakeFirebaseFirestore _db;
late _SpyFeed _feed;
MediaStorage? _storageOverride;
late _FakeStorage _storage;
bool? _result;

PostModel _post(String authorId, {bool video = false}) => PostModel(
      id: 'p1',
      authorId: authorId,
      author: PostAuthor(id: authorId, firstname: 'Anna', lastname: 'Clark'),
      establishment: const PostEstablishment(id: 'e1', name: 'Le Barav'),
      description: 'Super vin',
      rating: 4,
      media: [PostMedia(type: video ? PostMediaType.video : PostMediaType.photo, url: 'https://x/y')],
    );

Future<void> _seed() async {
  _db = FakeFirebaseFirestore();
  _storage = _FakeStorage();
  _storageOverride = null;
  _feed = _SpyFeed(PostRepository(_db));
  _result = null;
  await _db.collection(FsCollections.posts).doc('p1').set({
    'authorId': 'me', 'status': 'published', 'description': 'Super vin', 'rating': 4, 'likeCount': 3,
    'establishmentId': 'e1', 'establishment': {'id': 'e1', 'name': 'Le Barav'},
  });
  await _db.collection(FsCollections.users).doc('me').set({'userData': {'postCount': 5}});
}

Future<void> _pump(WidgetTester tester, PostModel post) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      postRepositoryProvider.overrideWithValue(PostRepository(_db)),
      mediaStorageProvider.overrideWithValue(_storageOverride ?? _storage),
      feedControllerProvider.overrideWith((ref) => _feed),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Consumer(builder: (context, ref, _) => TextButton(onPressed: () async => _result = await PostActions.moreOnPost(context, ref, post), child: const Text('open'))),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<Map<String, dynamic>?> _stored() async => (await _db.collection(FsCollections.posts).doc('p1').get()).data();

void main() {
  setUp(() {
    currentAuthUid = () => 'me';
    return _seed();
  });

  testWidgets('mon post : Modifier et Supprimer, sans Signaler ni Bloquer', (tester) async {
    await _pump(tester, _post('me'));
    expect(find.text('app.feed.comments.edit'), findsOneWidget);
    expect(find.text('app.feed.comments.delete'), findsOneWidget);
    expect(find.text('app.feed.actions.report-post'), findsNothing);
    expect(find.text('app.feed.actions.block'), findsNothing);
  });

  testWidgets('post d\'autrui : le menu actuel, sans Modifier', (tester) async {
    await _pump(tester, _post('anna'));
    expect(find.text('app.feed.actions.report-post'), findsOneWidget);
    expect(find.text('app.feed.actions.report-user'), findsOneWidget);
    expect(find.text('app.feed.actions.block'), findsOneWidget);
    expect(find.text('app.feed.comments.edit'), findsNothing);
    expect(find.text('app.feed.comments.delete'), findsNothing);
  });

  testWidgets('Supprimer puis Annuler : rien n\'est écrit', (tester) async {
    await _pump(tester, _post('me'));
    await tester.tap(find.text('app.feed.comments.delete'));
    await tester.pumpAndSettle();
    expect(find.text('app.feed.actions.delete-post-title'), findsOneWidget);
    await tester.tap(find.text('utils.cancel'));
    await tester.pumpAndSettle();
    expect(await _stored(), isNotNull);
    expect(_storage.deleted, isEmpty);
    expect(_result, isFalse);
  });

  testWidgets('Supprimer puis confirmer : post supprimé, postCount -1, médias Storage retirés', (tester) async {
    await _pump(tester, _post('me'));
    await tester.tap(find.text('app.feed.comments.delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.feed.actions.delete-post-confirm'));
    await tester.pumpAndSettle();
    expect(await _stored(), isNull);
    final user = (await _db.collection(FsCollections.users).doc('me').get()).data()!['userData'] as Map;
    expect(user['postCount'], 4);
    expect(_storage.deleted, ['posts/me/p1.jpg']);
    expect(_result, isTrue);
    expect(_feed.forgotten, ['p1']);
  });

  testWidgets('Supprimer : le post quitte le fil et la page se ferme sans attendre Storage', (tester) async {
    _storageOverride = _HangingStorage();
    await _pump(tester, _post('me'));
    await tester.tap(find.text('app.feed.comments.delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.feed.actions.delete-post-confirm'));
    await tester.pumpAndSettle();
    expect(_result, isTrue);
    expect(_feed.forgotten, ['p1']);
  });

  testWidgets('Supprimer une vidéo : le fichier et sa vignette sont retirés', (tester) async {
    await _pump(tester, _post('me', video: true));
    await tester.tap(find.text('app.feed.comments.delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.feed.actions.delete-post-confirm'));
    await tester.pumpAndSettle();
    expect(_storage.deleted, ['posts/me/p1.mp4', 'posts/me/p1_thumb.jpg']);
  });

  Future<void> openEdit(WidgetTester tester) async {
    await _pump(tester, _post('me'));
    await tester.tap(find.text('app.feed.comments.edit'));
    await tester.pumpAndSettle();
  }

  testWidgets('Modifier : feuille pré-remplie avec le texte et la note du post', (tester) async {
    await openEdit(tester);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Super vin');
    expect(find.text('4/5'), findsOneWidget);
  });

  testWidgets('Modifier : texte vidé, Enregistrer est inactif', (tester) async {
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    await tester.tap(find.text('app.feed.actions.save'));
    await tester.pumpAndSettle();
    expect((await _stored())!['description'], 'Super vin');
  });

  testWidgets('Modifier : la saisie est plafonnée à 2000 caractères', (tester) async {
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'a' * 2001);
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text.length, 2000);
  });

  testWidgets('Modifier : enregistre description et note sans toucher aux autres champs', (tester) async {
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Vin corrigé');
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(4)); // 4 -> 5 étoiles
    await tester.pump();
    await tester.tap(find.text('app.feed.actions.save'));
    await tester.pumpAndSettle();
    final s = (await _stored())!;
    expect(s['description'], 'Vin corrigé');
    expect(s['rating'], 5);
    expect(s['likeCount'], 3);
    expect(s['authorId'], 'me');
    expect(find.byType(TextField), findsNothing); // feuille fermée
  });
}
