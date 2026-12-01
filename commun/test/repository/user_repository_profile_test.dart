import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('watchProfile : doc absent → null, doc présent → PublicProfile, live', () async {
    final db = FakeFirebaseFirestore();
    final repo = UserRepository(db);
    final values = <PublicProfile?>[];
    final sub = repo.watchProfile('anna').listen(values.add);
    await Future<void>.delayed(Duration.zero);
    await db.collection('users').doc('anna').set({'firstname': 'Anna', 'lastname': 'Clark', 'userData': {'bio': 'hi', 'followerCount': 3}});
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(values.first, isNull);
    expect(values.last!.displayName, 'Anna Clark');
    expect(values.last!.followerCount, 3);
    expect(values.last!.id, 'anna');
  });
  test('watchProfile : doc malformé → null sans exception', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('bad').set({'firstname': 12, 'userData': 'oops'});
    expect(await UserRepository(db).watchProfile('bad').first, isNull);
  });
}
