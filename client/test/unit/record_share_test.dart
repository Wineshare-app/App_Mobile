import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/post_actions.dart';

class _FailingMark extends PostRepository {
  _FailingMark(super.db);
  @override
  Future<void> markShared({required String postId, required String uid}) => Future.error(StateError('permission-denied'));
}

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('posts').doc('p1').set({'shareCount': 0});
  });

  Future<int?> count() async => (await db.collection('posts').doc('p1').get()).data()!['shareCount'] as int?;

  test('partage abouti : compteur +1 et document de partage du compte (il notifie l\'auteur côté serveur)', () async {
    await PostActions.recordShare(PostRepository(db), 'p1', 'bob');

    expect(await count(), 1);
    expect((await db.collection('posts').doc('p1').collection('shares').doc('bob').get()).exists, isTrue);
  });

  test('repartager : le compteur monte encore, un seul document de partage', () async {
    await PostActions.recordShare(PostRepository(db), 'p1', 'bob');
    await PostActions.recordShare(PostRepository(db), 'p1', 'bob');

    expect(await count(), 2);
    expect((await db.collection('posts').doc('p1').collection('shares').get()).docs, hasLength(1));
  });

  test('document de partage refusé ou injoignable : le partage n\'échoue pas, le compteur est monté', () async {
    await PostActions.recordShare(_FailingMark(db), 'p1', 'bob');

    expect(await count(), 1);
  });

  test('sans compte : compteur seul, pas de document de partage', () async {
    await PostActions.recordShare(PostRepository(db), 'p1', null);

    expect(await count(), 1);
    expect((await db.collection('posts').doc('p1').collection('shares').get()).docs, isEmpty);
  });
}
