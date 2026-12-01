import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/reviews_provider.dart';

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', ownerUid: 'pro1');

Future<ProviderContainer> _container(List<({String id, num rating, int? note, DateTime at})> posts) async {
  final db = FakeFirebaseFirestore();
  for (final p in posts) {
    await db.collection('posts').doc(p.id).set({
      'authorId': 'u', 'status': 'published', 'establishmentId': 'le-barav',
      'author': const PostAuthor(id: 'u', firstname: 'A', lastname: 'B').toJson(),
      'establishment': const {'id': 'le-barav', 'name': 'Le Barav'},
      'rating': p.rating, if (p.note != null) 'establishmentRating': p.note, 'createdAt': Timestamp.fromDate(p.at),
    });
  }
  return ProviderContainer(overrides: [
    myEstablishmentProvider.overrideWith((_) => _est),
    postRepositoryProvider.overrideWithValue(PostRepository(db)),
  ]);
}

void main() {
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1, 15);

  test('reviewsThisMonthProvider : compte les publications notées créées depuis le 1er du mois', () async {
    final c = await _container([
      (id: 'a', rating: 4, note: null, at: now),
      (id: 'b', rating: 0, note: 5, at: now),
      (id: 'c', rating: 3, note: null, at: lastMonth),
    ]);
    addTearDown(c.dispose);
    expect(await c.read(reviewsThisMonthProvider.future), 2);
  });

  test('establishmentReviewsProvider : une publication à rating 0 mais notée d\'expérience reste listée', () async {
    final c = await _container([
      (id: 'a', rating: 0, note: 4, at: now),
      (id: 'b', rating: 0, note: null, at: now),
    ]);
    addTearDown(c.dispose);
    expect((await c.read(establishmentReviewsProvider.future)).map((p) => p.id), ['a']);
  });
}
