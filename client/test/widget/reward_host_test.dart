import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/reward_provider.dart';
import 'package:wineshare/repository/reward_repository.dart';
import 'package:wineshare/view/shell/reward_host.dart';

void main() {
  late FakeFirebaseFirestore db;
  late RewardRepository repo;
  const uid = 'anna';

  Future<void> reward(String id, Map<String, dynamic> data) => db.collection('users').doc(uid).collection('rewards').doc(id).set(data);
  Future<bool> shown(String id) async => (await db.collection('users').doc(uid).collection('rewards').doc(id).get()).get('shown') as bool;

  Widget host() => ProviderScope(
        overrides: [
          pendingRewardsProvider.overrideWith((ref) => repo.watchPending(uid)),
          rewardRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: RewardHost(child: Scaffold(body: Text('page')))),
      );

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = RewardRepository(db);
  });

  testWidgets('annonce un jalon par la modale, « Super ! » la ferme et la marque vue', (tester) async {
    await reward('establishments-10', {'kind': 'establishments', 'points': 50, 'count': 10, 'balanceBefore': 320, 'shown': false});
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('+50'), findsOneWidget);
    expect(find.text('app.rewards.ok'), findsOneWidget); // sans traductions chargées, `.tr()` rend la clé

    await tester.tap(find.text('app.rewards.ok'));
    await tester.pumpAndSettle();

    expect(find.text('+50'), findsNothing);
    expect(await shown('establishments-10'), isTrue);
  });

  testWidgets('rien à annoncer : aucune modale', (tester) async {
    await reward('glasses-25', {'kind': 'glasses', 'points': 100, 'count': 25, 'balanceBefore': 0, 'shown': true});
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('app.rewards.ok'), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets('deux jalons : l\'un après l\'autre, chacun marqué vu', (tester) async {
    await reward('establishments-10', {'kind': 'establishments', 'points': 50, 'count': 10, 'balanceBefore': 320, 'shown': false});
    await reward('glasses-25', {'kind': 'glasses', 'points': 100, 'count': 25, 'balanceBefore': 370, 'shown': false});
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Un seul à la fois, jamais deux modales empilées.
    expect(find.text('app.rewards.ok'), findsOneWidget);
    await tester.tap(find.text('app.rewards.ok'));
    await tester.pumpAndSettle();
    expect(find.text('app.rewards.ok'), findsOneWidget);
    await tester.tap(find.text('app.rewards.ok'));
    await tester.pumpAndSettle();

    expect(find.text('app.rewards.ok'), findsNothing);
    expect(await shown('establishments-10'), isTrue);
    expect(await shown('glasses-25'), isTrue);
  });
}
