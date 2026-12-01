import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> postJson(int i) => {
      'authorId': 'anna', 'author': {'id': 'anna', 'firstname': 'Anna', 'lastname': 'Clark'},
      'establishmentId': 'e', 'establishment': {'id': 'e', 'name': 'E'}, 'media': [{'type': 'photo', 'url': 'u'}],
      'createdAt': Timestamp.fromDate(DateTime(2026, 1, 1).add(Duration(minutes: i))), 'status': 'published',
    };

class _FailingFollow extends FollowRepository {
  _FailingFollow(super.db);
  @override
  Future<void> follow(String me, String uid) => Future.error(StateError('offline'));
}

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('users').doc('anna').set({'firstname': 'Anna', 'lastname': 'Clark', 'userData': {'followerCount': 10, 'postCount': 3}});
    await db.collection('users').doc('me').set({'firstname': 'Me', 'userData': <String, dynamic>{}});
    for (var i = 0; i < 3; i++) {
      await db.collection('posts').doc('p$i').set(postJson(i));
    }
  });
  ProfileController make({String uid = 'anna', String? me = 'me', PostAuthor? author, FollowRepository? follows}) => ProfileController(
      users: UserRepository(db), posts: PostRepository(db), follows: follows ?? FollowRepository(db), uid: uid, me: me, author: author);
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

  test('charge profil + posts + isFollowing', () async {
    final c = make();
    await settle();
    expect(c.state.profileLoaded, isTrue); expect(c.state.profile!.displayName, 'Anna Clark');
    expect(c.state.posts.length, 3); expect(c.state.postsLoaded, isTrue); expect(c.state.isFollowing, isFalse);
    expect(c.canFollow, isTrue); expect(c.isMe, isFalse);
    c.dispose();
  });
  test('doc absent + snapshot → mode dégradé, pas de follow', () async {
    final c = make(uid: 'ghost', author: const PostAuthor(id: 'ghost', firstname: 'G', lastname: 'H'));
    await settle();
    expect(c.state.profileMissing, isTrue); expect(c.state.profile!.displayName, 'G H'); expect(c.state.profile!.followerCount, 0);
    expect(c.canFollow, isFalse);
    c.dispose();
  });
  test('doc absent sans snapshot → profile null', () async {
    final c = make(uid: 'ghost');
    await settle();
    expect(c.state.profileLoaded, isTrue); expect(c.state.profile, isNull); expect(c.state.profileMissing, isTrue);
    c.dispose();
  });
  test('uid == me → isMe, pas de flux follow', () async {
    final c = make(uid: 'me');
    await settle();
    expect(c.isMe, isTrue); expect(c.canFollow, isFalse);
    c.dispose();
  });
  test('toggleFollow optimiste puis confirmé par le stream', () async {
    final c = make();
    await settle();
    final ok = await c.toggleFollow();
    await settle();
    expect(ok, isTrue); expect(c.state.isFollowing, isTrue); expect(c.state.profile!.followerCount, 11);
    await c.toggleFollow();
    await settle();
    expect(c.state.isFollowing, isFalse); expect(c.state.profile!.followerCount, 10);
    c.dispose();
  });
  test('toggleFollow en échec → rollback', () async {
    final c = make(follows: _FailingFollow(db));
    await settle();
    final ok = await c.toggleFollow();
    expect(ok, isFalse); expect(c.state.isFollowing, isFalse); expect(c.state.profile!.followerCount, 10); expect(c.state.error, isNotNull);
    c.dispose();
  });
  test('invité : toggleFollow no-op → true, aucune écriture', () async {
    final c = make(me: null);
    await settle();
    expect(await c.toggleFollow(), isTrue);
    expect(c.state.isFollowing, isFalse);
    c.dispose();
  });
  test('double tap (busyFollow) → true, aucune écriture supplémentaire (I2)', () async {
    final c = make();
    await settle();
    final first = c.toggleFollow(); // en cours (busyFollow)
    expect(await c.toggleFollow(), isTrue); // second tap pendant l'écriture : no-op, pas une erreur
    await first;
    await settle();
    expect(c.state.isFollowing, isTrue); expect(c.state.profile!.followerCount, 11);
    c.dispose();
  });
  test('loadMore : page < 20 → exhausted', () async {
    final c = make();
    await settle();
    await c.loadMore();
    expect(c.state.exhausted, isTrue); expect(c.state.loadingMore, isFalse);
    c.dispose();
  });
  test('page 1 déjà < 20 posts → exhausted sans loadMore (Minor 1)', () async {
    final c = make();
    await settle();
    expect(c.state.posts.length, 3); expect(c.state.exhausted, isTrue); expect(c.state.loadingMore, isFalse);
    c.dispose();
  });
}
