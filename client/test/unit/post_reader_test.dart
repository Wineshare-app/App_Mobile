import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/post_provider.dart';

const _post = {
  'authorId': 'anna',
  'status': 'published',
  'author': {'id': 'anna', 'firstname': 'Anna', 'lastname': 'Clark'},
  'establishmentId': 'e1',
  'establishment': {'id': 'e1', 'name': 'Le Barav', 'city': 'Paris'},
  'description': 'Un très bon vin',
  'likeCount': 18,
};

void main() {
  late FakeFirebaseFirestore db;
  late PostReader reader;

  setUp(() {
    db = FakeFirebaseFirestore();
    reader = PostReader(db);
  });

  test('lit la publication par son id', () async {
    await db.collection(FsCollections.posts).doc('p1').set(_post);

    final post = await reader.watch('p1').first;

    expect(post?.id, 'p1');
    expect(post?.author.displayName, 'Anna Clark');
    expect(post?.likeCount, 18);
  });

  test('suit les compteurs en temps réel', () async {
    final ref = db.collection(FsCollections.posts).doc('p1');
    await ref.set(_post);
    final counts = reader.watch('p1').map((p) => p?.likeCount);

    expect(counts, emitsInOrder([18, 19]));
    await Future<void>.delayed(Duration.zero);
    await ref.update({'likeCount': FieldValue.increment(1)});
  });

  test('absente (supprimée) : null', () async {
    expect(await reader.watch('ghost').first, isNull);
  });

  test('illisible (auteur manquant) : null, sans exception', () async {
    await db.collection(FsCollections.posts).doc('p1').set({'authorId': 'anna', 'description': 'x'});

    expect(await reader.watch('p1').first, isNull);
  });
}
