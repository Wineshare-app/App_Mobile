import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late FollowRepository repo;
  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = FollowRepository(db);
    await db.collection('users').doc('me').set({'userData': {'followingCount': 0}});
    await db.collection('users').doc('anna').set({'userData': {'followerCount': 5}});
  });
  Future<int> count(String uid, String field) async => ((await db.collection('users').doc(uid).get()).data()!['userData'] as Map)[field] as int;

  test('follow écrit les deux arêtes et les compteurs, idempotent', () async {
    await repo.follow('me', 'anna');
    await repo.follow('me', 'anna');
    expect((await db.collection('users').doc('me').collection('following').doc('anna').get()).exists, isTrue);
    expect((await db.collection('users').doc('anna').collection('followers').doc('me').get()).exists, isTrue);
    expect(await count('anna', 'followerCount'), 6);
    expect(await count('me', 'followingCount'), 1);
    expect(await repo.watchIsFollowing('me', 'anna').first, isTrue);
  });
  test('unfollow retire tout, idempotent, jamais négatif côté données', () async {
    await repo.follow('me', 'anna');
    await repo.unfollow('me', 'anna');
    await repo.unfollow('me', 'anna');
    expect((await db.collection('users').doc('me').collection('following').doc('anna').get()).exists, isFalse);
    expect(await count('anna', 'followerCount'), 5);
    expect(await count('me', 'followingCount'), 0);
    expect(await repo.watchIsFollowing('me', 'anna').first, isFalse);
  });
  test('se suivre soi-même ne fait rien', () async {
    await repo.follow('me', 'me');
    expect((await db.collection('users').doc('me').collection('following').get()).docs, isEmpty);
  });
  test('watchIsFollowing est live', () async {
    final values = <bool>[];
    final sub = repo.watchIsFollowing('me', 'anna').listen(values.add);
    await Future<void>.delayed(Duration.zero);
    await repo.follow('me', 'anna');
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(values, [false, true]);
  });
  test('follow crée les docs users absents (merge), rien n\'est perdu (C1)', () async {
    await repo.follow('me2', 'ghost');
    expect((await db.collection('users').doc('me2').collection('following').doc('ghost').get()).exists, isTrue);
    expect((await db.collection('users').doc('ghost').collection('followers').doc('me2').get()).exists, isTrue);
    final target = await db.collection('users').doc('ghost').get();
    expect(target.exists, isTrue);
    expect((target.data()!['userData'] as Map)['followerCount'], 1);
    final me = await db.collection('users').doc('me2').get();
    expect(me.exists, isTrue);
    expect((me.data()!['userData'] as Map)['followingCount'], 1);
  });
}
