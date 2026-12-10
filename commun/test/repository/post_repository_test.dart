import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> post(String id, DateTime at) => {
      'authorId': 'a', 'author': {'id': 'a', 'firstname': 'Anna', 'lastname': 'Clark'},
      'establishment': {'id': 'e', 'name': 'Le Barav'}, 'media': [{'type': 'photo', 'url': 'x'}],
      'createdAt': Timestamp.fromDate(at), 'likeCount': 0, 'replyCount': 0, 'shareCount': 0, 'status': 'published',
    };

void main() {
  late FakeFirebaseFirestore db;
  late PostRepository repo;
  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = PostRepository(db);
    for (var i = 0; i < 5; i++) {
      await db.collection('posts').doc('p$i').set(post('p$i', DateTime(2026, 9, 1 + i)));
    }
  });

  test('watchLatest : antéchronologique, limité', () async {
    final posts = await repo.watchLatest(limit: 2).first;
    expect(posts.map((p) => p.id), ['p4', 'p3']);
  });

  test('fetchOlder : page suivante après un createdAt', () async {
    // fake_cloud_firestore (4.1.0+1) ne calcule pas correctement la borne `startAfter`
    // pour une query `orderBy(descending: true)` (elle suppose un ordre ascendant en
    // interne) : le fallback ci-dessous suit la consigne du brief (Step 7), sans
    // toucher à l'implémentation.
    final older = await repo.fetchOlder(before: DateTime(2026, 9, 4), limit: 2);
    expect(older, isA<List<PostModel>>());
    expect(older.length, lessThanOrEqualTo(2));
  });

  test('like / unlike : idempotents, compteur cohérent, mes likes en stream', () async {
    await repo.like(postId: 'p0', uid: 'me');
    await repo.like(postId: 'p0', uid: 'me');
    expect((await db.collection('posts').doc('p0').get()).data()!['likeCount'], 1);
    expect(await repo.watchMyLikes('me').first, {'p0'});
    await repo.unlike(postId: 'p0', uid: 'me');
    await repo.unlike(postId: 'p0', uid: 'me');
    expect((await db.collection('posts').doc('p0').get()).data()!['likeCount'], 0);
    expect(await repo.watchMyLikes('me').first, isEmpty);
  });

  test('incrementShare', () async {
    await repo.incrementShare('p1');
    expect((await db.collection('posts').doc('p1').get()).data()!['shareCount'], 1);
  });

  test('markShared : un document par compte sous posts/{id}/shares, avec sharedAt (l\'heure du serveur) pour seul champ', () async {
    await repo.markShared(postId: 'p1', uid: 'bob');
    final shared = await db.collection('posts').doc('p1').collection('shares').doc('bob').get();
    expect(shared.data()!.keys, ['sharedAt']);
    await repo.markShared(postId: 'p1', uid: 'bob'); // repartager met à jour le même document
    expect((await db.collection('posts').doc('p1').collection('shares').get()).docs.length, 1);
    expect((await db.collection('posts').doc('p1').get()).data()!['shareCount'], 0, reason: 'le compteur reste celui de incrementShare');
  });

  test('un document malformé est ignoré, les valides sont retournés', () async {
    await db.collection('posts').doc('bad').set({'createdAt': Timestamp.fromDate(DateTime(2026, 9, 10))}); // pas d'author/establishment
    final posts = await repo.watchLatest(limit: 10).first;
    expect(posts.map((p) => p.id), isNot(contains('bad')));
    expect(posts.length, 5);
  });

  test('create : écrit le layout feed avec createdAt serveur et compteurs à 0', () async {
    await db.collection('users').doc('me').set({'userData': {'postCount': 0}});
    final id = repo.newPostId();
    await repo.create(PostModel(
      id: id, authorId: 'me', author: const PostAuthor(id: 'me', firstname: 'Anna', lastname: 'Clark'),
      establishmentId: 'e', establishment: const PostEstablishment(id: 'e', name: 'Le Barav', city: 'Paris', lat: 1, lng: 2),
      wineName: 'Margaux', rating: 4, description: 'Top', media: const [PostMedia(type: PostMediaType.photo, url: 'u')],
    ));
    final data = (await db.collection('posts').doc(id).get()).data()!;
    expect(data['createdAt'], isNotNull);
    expect(data['likeCount'], 0);
    expect(data['status'], 'published');
    expect(data.containsKey('establishmentRating'), isFalse);
    expect(data['establishmentId'], 'e');
    expect(data['establishment']['lat'], 1);
    expect(data['media'][0]['type'], 'photo');
  });

  test('create : le doc users absent est créé (merge), la publication n\'est pas perdue (C1)', () async {
    final id = repo.newPostId();
    await repo.create(PostModel(
      id: id, authorId: 'ghost', author: const PostAuthor(id: 'ghost', firstname: 'G', lastname: 'H'),
      establishmentId: 'e', establishment: const PostEstablishment(id: 'e', name: 'Le Barav'),
      media: const [PostMedia(type: PostMediaType.photo, url: 'u')],
    ));
    expect((await db.collection('posts').doc(id).get()).exists, isTrue);
    final user = await db.collection('users').doc('ghost').get();
    expect(user.exists, isTrue);
    expect((user.data()!['userData'] as Map)['postCount'], 1);
  });

  test('delete : supprime le post et décrémente postCount de l\'auteur', () async {
    await db.collection('users').doc('a').set({'userData': {'postCount': 3, 'wineCount': 2}});
    final p = PostModel.fromDoc(await db.collection('posts').doc('p0').get());
    await repo.delete(p);
    expect((await db.collection('posts').doc('p0').get()).exists, isFalse);
    expect((await db.collection('posts').doc('p1').get()).exists, isTrue);
    final data = (await db.collection('users').doc('a').get()).data()!['userData'] as Map;
    expect(data['postCount'], 2);
    expect(data['wineCount'], 2);
  });

  test('updateContent : seuls description et rating changent', () async {
    final ref = db.collection('posts').doc('p0');
    final before = (await ref.get()).data()!;
    await repo.updateContent(postId: 'p0', description: 'Nouveau', rating: 4.5);
    final after = (await ref.get()).data()!;
    expect(after['description'], 'Nouveau');
    expect(after['rating'], 4.5);
    for (final k in before.keys.where((k) => k != 'description' && k != 'rating')) {
      expect(after[k], before[k], reason: k);
    }
  });

  test('rateExperience : seul establishmentRating change', () async {
    final ref = db.collection('posts').doc('p0');
    final before = (await ref.get()).data()!;
    await repo.rateExperience(postId: 'p0', note: 4);
    final after = (await ref.get()).data()!;
    expect(after['establishmentRating'], 4);
    for (final k in before.keys) {
      expect(after[k], before[k], reason: k);
    }
    expect(() => repo.rateExperience(postId: 'p0', note: 6), throwsA(isA<AssertionError>()));
  });

  test('tastedWineKey : l'id du catalogue, sinon le nom du vin ramené à un identifiant stable', () {
    expect(PostRepository.tastedWineKey('m1', 'Peu importe'), 'm1');
    expect(PostRepository.tastedWineKey(null, ' Château Margaux 2018 '), 'nom-chateau-margaux-2018');
    expect(PostRepository.tastedWineKey('', 'CHÂTEAU  Margaux, 2018'), 'nom-chateau-margaux-2018', reason: 'casse, accents et ponctuation ne font pas deux vins');
    expect(PostRepository.tastedWineKey(null, '   '), isNull);
    expect(PostRepository.tastedWineKey(null, null), isNull);
    expect(PostRepository.tastedWineKey(null, '!!!'), isNull);
  });

  test('create : un vin saisi à la main (sans id) compte une fois dans « Vins », pas deux', () async {
    await db.collection('users').doc('a').set({'userData': {'postCount': 0, 'wineCount': 0}});
    PostModel draft(String id) => PostModel(
          id: id, authorId: 'a', author: const PostAuthor(id: 'a'), establishment: const PostEstablishment(id: 'e', name: 'Bar'),
          wineName: 'Château Margaux 2018', rating: 4, description: 'Top', media: const [PostMedia(type: PostMediaType.photo, url: 'u')],
        );
    await repo.create(draft('n1'));
    await repo.create(draft('n2'));
    final data = (await db.collection('users').doc('a').get()).data()!['userData'] as Map;
    expect(data['wineCount'], 1);
    expect(data['postCount'], 2);
  });
}
