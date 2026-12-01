import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/stats_repository.dart';

void main() {
  test('watchRange ne rend que les documents de la plage, compteurs numériques seuls', () async {
    final db = FakeFirebaseFirestore();
    final stats = db.collection(FsCollections.establishments).doc('le-barav').collection('stats');
    await stats.doc('d-2026-09-09').set({'date': '2026-09-09', 'clicks': 9}); // avant la plage
    await stats.doc('d-2026-09-10').set({'date': '2026-09-10', 'clicks': 1});
    await stats.doc('d-2026-09-23').set({'date': '2026-09-23', 'likes': 2, 'profileViews': 5});
    await stats.doc('m-2026-09').set({'date': '2026-09', 'clicks': 3}); // autre famille
    await db.collection(FsCollections.establishments).doc('autre').collection('stats').doc('d-2026-09-23').set({'clicks': 50});

    final docs = await StatsRepository(db).watchRange('le-barav', from: 'd-2026-09-10', to: 'd-2026-09-23').first;

    expect(docs, {
      'd-2026-09-10': {'clicks': 1},
      'd-2026-09-23': {'likes': 2, 'profileViews': 5},
    });
  });
}
