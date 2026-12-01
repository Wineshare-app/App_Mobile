import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/contact_update.dart';

void main() {
  test('n\'écrit que le prénom et le nom (rognés) : pseudo et photo restent', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.users).doc('u1').set({'firstname': 'A', 'lastname': 'B', 'pseudo': 'Le Barhaton', 'profileImage': 'https://x/logo.jpg'});
    await updateContactName(db, uid: 'u1', firstname: '  Jordan ', lastname: 'Martin  ');
    final d = (await db.collection(FsCollections.users).doc('u1').get()).data()!;
    expect(d, {'firstname': 'Jordan', 'lastname': 'Martin', 'pseudo': 'Le Barhaton', 'profileImage': 'https://x/logo.jpg'});
  });
}
