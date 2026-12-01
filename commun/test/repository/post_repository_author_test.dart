import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> postJson(String author, DateTime at, {String status = 'published', String? wineId}) => {
      'authorId': author, 'author': {'id': author, 'firstname': 'A', 'lastname': 'B'},
      'establishmentId': 'e', 'establishment': {'id': 'e', 'name': 'E', 'city': 'Paris'},
      'media': [{'type': 'photo', 'url': 'u'}], 'createdAt': Timestamp.fromDate(at), 'status': status,
      if (wineId != null) 'wineId': wineId,
    };

void main() {
  late FakeFirebaseFirestore db;
  late PostRepository repo;
  setUp(() { db = FakeFirebaseFirestore(); repo = PostRepository(db); });

  test('watchByAuthor : filtre auteur + status, ordre desc', () async {
    final t0 = DateTime(2026, 1, 1);
    await db.collection('posts').doc('a1').set(postJson('anna', t0));
    await db.collection('posts').doc('a2').set(postJson('anna', t0.add(const Duration(hours: 1))));
    await db.collection('posts').doc('a3').set(postJson('anna', t0.add(const Duration(hours: 2)), status: 'hidden'));
    await db.collection('posts').doc('d1').set(postJson('david', t0.add(const Duration(hours: 3))));
    final posts = await repo.watchByAuthor('anna').first;
    expect(posts.map((p) => p.id), ['a2', 'a1']);
  });
  test('fetchOlderByAuthor : curseur createdAt', () async {
    final t0 = DateTime(2026, 1, 1);
    for (var i = 0; i < 5; i++) {
      await db.collection('posts').doc('a$i').set(postJson('anna', t0.add(Duration(hours: i))));
    }
    final older = await repo.fetchOlderByAuthor('anna', before: t0.add(const Duration(hours: 2)), limit: 10);
    // fake_cloud_firestore gère mal startAfter en desc : on vérifie seulement l'auteur et l'exclusion du curseur.
    expect(older.every((p) => p.authorId == 'anna'), isTrue);
    expect(older.any((p) => p.id == 'a2'), isFalse);
  });
  test('create : post + postCount, wineCount une seule fois par vin', () async {
    await db.collection('users').doc('anna').set({'userData': {'postCount': 0}});
    PostModel draft(String id, String? wine) => PostModel(
        id: id, authorId: 'anna', author: const PostAuthor(id: 'anna'), establishmentId: 'e',
        establishment: const PostEstablishment(id: 'e', name: 'E'), wineId: wine, media: const [PostMedia(type: PostMediaType.photo, url: 'u')]);
    await repo.create(draft('p1', 'margaux'));
    await repo.create(draft('p2', 'margaux'));
    await repo.create(draft('p3', null));
    final data = (await db.collection('users').doc('anna').get()).data()!['userData'] as Map;
    expect(data['postCount'], 3);
    expect(data['wineCount'], 1);
    expect((await db.collection('users').doc('anna').collection('tastedWines').doc('margaux').get()).exists, isTrue);
    expect((await db.collection('posts').doc('p1').get()).data()!['status'], 'published');
  });
}
