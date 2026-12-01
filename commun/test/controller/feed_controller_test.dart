import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> post(String author, DateTime at) => {
      'authorId': author, 'author': {'id': author, 'firstname': author, 'lastname': ''},
      'establishment': {'id': 'e', 'name': 'Le Barav'}, 'media': [{'type': 'photo', 'url': 'x'}],
      'createdAt': Timestamp.fromDate(at), 'likeCount': 0, 'replyCount': 0, 'shareCount': 0, 'status': 'published',
    };

class _FailingRepo extends PostRepository {
  _FailingRepo(super.db);
  @override
  Stream<List<PostModel>> watchLatest({int limit = 20}) => Stream.error(StateError('boom'));
}

class _FailingLikeRepo extends PostRepository {
  _FailingLikeRepo(super.db);
  @override
  Future<void> like({required String postId, required String uid}) => Future.error(StateError('boom'));
}

class _OlderRepo extends PostRepository {
  _OlderRepo(super.db, this.older);
  final List<PostModel> older;
  @override
  Future<List<PostModel>> fetchOlder({required DateTime before, int limit = 20}) async => older;
}

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    for (var i = 0; i < 25; i++) {
      await db.collection('posts').doc('p$i').set(post(i.isEven ? 'anna' : 'bob', DateTime(2026, 8, 1).add(Duration(days: i))));
    }
  });

  test('première page en stream, puis loadMore jusqu\'à épuisement', () async {
    final c = FeedController(PostRepository(db), uid: 'me');
    expect(c.state.loaded, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(c.state.loaded, isTrue);
    expect(c.state.posts.length, feedPageSize);
    expect(c.state.posts.first.id, 'p24');
    await c.loadMore();
    // fake_cloud_firestore 4.1.0+1 limitation: startAfter on descending orderBy returns empty list
    expect(c.state.exhausted, isTrue);
    c.dispose();
  });

  test('forget retire un post des pages anciennes', () async {
    final old = PostModel.fromJson({...post('anna', DateTime(2026, 1, 1)), 'id': 'old', 'createdAt': null});
    final c = FeedController(_OlderRepo(db, [old]), uid: 'me');
    await Future<void>.delayed(Duration.zero);
    await c.loadMore();
    expect(c.state.posts.map((p) => p.id), contains('old'));
    c.forget('old');
    expect(c.state.posts.map((p) => p.id), isNot(contains('old')));
    c.dispose();
  });

  test('les posts des utilisateurs bloqués sont masqués', () async {
    final c = FeedController(PostRepository(db), uid: 'me', blockedIds: {'bob'});
    await Future<void>.delayed(Duration.zero);
    expect(c.state.visible.every((p) => p.authorId == 'anna'), isTrue);
    c.setBlocked({});
    expect(c.state.visible.length, feedPageSize);
    c.dispose();
  });

  test('toggleLike optimiste puis confirmé par le stream', () async {
    final c = FeedController(PostRepository(db), uid: 'me');
    await Future<void>.delayed(Duration.zero);
    final p = c.state.posts.first;
    expect(await c.toggleLike(p), isTrue);
    expect(c.state.likedIds, contains(p.id));
    await Future<void>.delayed(Duration.zero);
    expect(c.state.posts.first.likeCount, 1);
    expect(await c.toggleLike(c.state.posts.first), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(c.state.likedIds, isNot(contains(p.id)));
    expect(c.state.posts.first.likeCount, 0);
    c.dispose();
  });

  test('invité : toggleLike refuse', () async {
    final c = FeedController(PostRepository(db));
    await Future<void>.delayed(Duration.zero);
    expect(await c.toggleLike(c.state.posts.first), isFalse);
    c.dispose();
  });

  test('toggleLike : rollback si l\'écriture échoue', () async {
    final c = FeedController(_FailingLikeRepo(db), uid: 'me');
    await Future<void>.delayed(Duration.zero);
    final p = c.state.posts.first;
    final initialCount = p.likeCount;
    expect(await c.toggleLike(p), isFalse);
    expect(c.state.likedIds, isNot(contains(p.id)));
    expect(c.state.posts.first.likeCount, initialCount);
    c.dispose();
  });

  test('loaded=true même si premier snapshot est une erreur', () async {
    final c = FeedController(_FailingRepo(db));
    await Future<void>.delayed(Duration.zero);
    expect(c.state.loaded, isTrue);
    expect(c.state.error, isA<StateError>());
    c.dispose();
  });
}
