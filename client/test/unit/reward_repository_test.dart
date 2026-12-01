import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/repository/reward_repository.dart';
import 'package:wineshare/util/reward_dialog.dart';

void main() {
  late FakeFirebaseFirestore db;
  late RewardRepository repo;
  const uid = 'anna';

  Future<void> reward(String id, Map<String, dynamic> data) => db.collection('users').doc(uid).collection('rewards').doc(id).set(data);

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = RewardRepository(db);
  });

  test('remonte les jalons à modale pas encore vus, avec leurs valeurs', () async {
    await reward('establishments-10', {'kind': 'establishments', 'points': 50, 'count': 10, 'balanceBefore': 320, 'shown': false});
    final pending = await repo.watchPending(uid).first;
    expect(pending, hasLength(1));
    expect(pending.single.kind, RewardKind.establishments);
    expect((pending.single.count, pending.single.points, pending.single.balanceBefore), (10, 50, 320));
    expect(pending.single.id, 'establishments-10');
  });

  test('ignore ce qui est déjà vu, ce qui n\'a pas de modale et les types inconnus', () async {
    await reward('glasses-25', {'kind': 'glasses', 'points': 100, 'count': 25, 'balanceBefore': 0, 'shown': true});
    await reward('tasting-p1', {'kind': 'tasting', 'points': 10, 'balanceBefore': 0, 'shown': true});
    await reward('referral-b', {'kind': 'referral', 'points': 100, 'balanceBefore': 0, 'shown': false}); // jamais écrit ainsi, mais sans maquette
    await reward('futur', {'kind': 'trophée', 'points': 5, 'count': 1, 'balanceBefore': 0, 'shown': false});
    expect(await repo.watchPending(uid).first, isEmpty);
  });

  test('valeurs mal typées ou absentes : lues comme 0, sans planter', () async {
    await reward('glasses-25', {'kind': 'glasses', 'points': '100', 'shown': false});
    final r = (await repo.watchPending(uid).first).single;
    expect((r.count, r.points, r.balanceBefore), (0, 0, 0));
  });

  test('markShown retire la récompense de la file', () async {
    await reward('establishments-10', {'kind': 'establishments', 'points': 50, 'count': 10, 'balanceBefore': 320, 'shown': false});
    final pending = await repo.watchPending(uid).first;
    await repo.markShown(pending.single);
    expect(await repo.watchPending(uid).first, isEmpty);
    expect((await db.collection('users').doc(uid).collection('rewards').doc('establishments-10').get()).get('shown'), isTrue);
  });
}
