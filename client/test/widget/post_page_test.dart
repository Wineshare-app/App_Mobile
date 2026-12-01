import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/provider/post_provider.dart';
import 'package:wineshare/view/page/post/post_page.dart';

const _post = {
  'authorId': 'anna',
  'status': 'published',
  'author': {'id': 'anna', 'firstname': 'Anna', 'lastname': 'Clark'},
  'establishmentId': 'e1',
  'establishment': {'id': 'e1', 'name': 'Le Barav', 'city': 'Paris'},
  'description': 'Un très bon vin',
  'likeCount': 18,
  'replyCount': 10,
};

Future<void> _pump(WidgetTester tester, {required FakeFirebaseFirestore db, String id = 'p1', Stream<PostModel?>? stream, bool settle = true, String? me}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      // `userProvider` (core) exige GetIt, jamais initialisé en test : invité neutre.
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      myUidProvider.overrideWithValue(me),
      postReaderProvider.overrideWithValue(PostReader(db)),
      feedControllerProvider.overrideWith((ref) => FeedController(PostRepository(db))),
      if (stream != null) postProvider.overrideWith((ref, id) => stream),
    ],
    child: MaterialApp(home: PostPage(id: id)),
  ));
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

void main() {
  testWidgets('affiche la publication avec la même carte que le fil', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.posts).doc('p1').set(_post);
    await _pump(tester, db: db);

    expect(find.byType(WsPostCard), findsOneWidget);
    expect(find.text('Anna Clark'), findsOneWidget);
    expect(find.text('Le Barav'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('app.feed.post-unavailable-title'), findsNothing);
  });

  testWidgets('« ⋯ » : présent sur mon post comme sur celui d\'un autre', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.posts).doc('p1').set(_post);

    await _pump(tester, db: db, me: 'anna');
    expect(find.byKey(const ValueKey(WsIcons.more)), findsOneWidget);

    await _pump(tester, db: db, me: 'julie');
    expect(find.byKey(const ValueKey(WsIcons.more)), findsOneWidget);
  });

  testWidgets('publication supprimée : état indisponible, sans carte', (tester) async {
    await _pump(tester, db: FakeFirebaseFirestore(), id: 'ghost');

    expect(find.text('app.feed.post-unavailable-title'), findsOneWidget);
    expect(find.text('app.feed.post-unavailable-message'), findsOneWidget);
    expect(find.byType(WsPostCard), findsNothing);
  });

  testWidgets('lecture en erreur : message d\'erreur et « Réessayer »', (tester) async {
    await _pump(tester, db: FakeFirebaseFirestore(), stream: Stream.error(StateError('réseau')));

    expect(find.text('app.feed.post-error-title'), findsOneWidget);
    expect(find.text('app.feed.retry'), findsOneWidget);
    expect(find.byType(WsPostCard), findsNothing);
  });

  testWidgets('chargement : indicateur de progression', (tester) async {
    final controller = StreamController<PostModel?>();
    addTearDown(controller.close);
    await _pump(tester, db: FakeFirebaseFirestore(), stream: controller.stream, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(WsPostCard), findsNothing);
  });
}
