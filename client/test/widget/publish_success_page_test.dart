import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/view/page/publish/publish_success_page.dart';

class _FailingPosts extends PostRepository {
  _FailingPosts(super.db);
  @override
  Future<void> rateExperience({required String postId, required int note}) => Future.error(StateError('réseau'));
}

const _post = PostModel(
  id: 'p1', authorId: 'u1', author: PostAuthor(id: 'u1', firstname: 'A', lastname: 'B'),
  establishmentId: 'le-barav', establishment: PostEstablishment(id: 'le-barav', name: 'Le Barav'), rating: 3,
);

Future<FakeFirebaseFirestore> _pump(WidgetTester tester, {bool failing = false}) async {
  final db = FakeFirebaseFirestore();
  await db.collection(FsCollections.establishments).doc('le-barav').set({'name': 'Le Barav', 'rating': 4.0, 'reviewsCount': 2});
  await db.collection(FsCollections.posts).doc('p1').set({'authorId': 'u1', 'establishmentId': 'le-barav', 'rating': 3});
  await tester.pumpWidget(ProviderScope(
    overrides: [postRepositoryProvider.overrideWithValue(failing ? _FailingPosts(db) : PostRepository(db))],
    child: MaterialApp(builder: EasyLoading.init(), home: const PublishSuccessPage(post: _post)),
  ));
  await tester.pump();
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(seconds: 3)); // minuteur du toast
}

void main() {
  testWidgets('« Valider ma note » écrit establishmentRating sur la publication, rien sur la fiche', (tester) async {
    final db = await _pump(tester);
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(3));
    await tester.pump();
    await tester.tap(find.text('app.publish.success.rate-submit'));
    await _settle(tester);

    expect((await db.collection(FsCollections.posts).doc('p1').get()).data()!['establishmentRating'], 4);
    final est = db.collection(FsCollections.establishments).doc('le-barav');
    expect((await est.get()).data()!['rating'], 4.0);
    expect((await est.get()).data()!['reviewsCount'], 2);
    expect((await est.collection('reviews').get()).docs, isEmpty);
  });

  testWidgets('échec d\'écriture : on reste sur l\'écran, rien n\'est écrit', (tester) async {
    final db = await _pump(tester, failing: true);
    await tester.tap(find.byIcon(WsGlyphs.starRoundedFilled).at(3));
    await tester.pump();
    await tester.tap(find.text('app.publish.success.rate-submit'));
    await _settle(tester);

    expect(find.byType(WsPublishSuccess), findsOneWidget);
    expect((await db.collection(FsCollections.posts).doc('p1').get()).data()!.containsKey('establishmentRating'), isFalse);
  });
}
