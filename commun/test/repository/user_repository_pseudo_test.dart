import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late UserRepository repo;

  Future<void> save(String uid, String? pseudo) => repo.updateProfile(uid: uid, firstname: 'A', lastname: 'B', pseudo: pseudo);
  Future<Map<String, dynamic>?> user(String uid) async => (await db.collection('users').doc(uid).get()).data();
  Future<Map<String, dynamic>?> reservation(String p) async => (await db.collection('pseudos').doc(p).get()).data();

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = UserRepository(db);
  });

  test('isValidPseudo : 3 à 20 caractères parmi lettres, chiffres, point et tiret bas', () {
    for (final ok in ['abc', 'Anna_wine', 'a.b-'.replaceAll('-', '_'), 'A' * 20]) {
      expect(isValidPseudo(ok), isTrue, reason: ok);
    }
    for (final ko in ['ab', 'A' * 21, 'Top ca', 'é-té', 'a@b', '']) {
      expect(isValidPseudo(ko), isFalse, reason: ko);
    }
  });

  test('enregistre le pseudo tel que saisi, sa version minuscule et la réservation', () async {
    await db.collection('users').doc('u1').set({});
    await save('u1', 'Kofi_K');
    final u = (await user('u1'))!;
    expect(u['pseudo'], 'Kofi_K');
    expect(u['pseudoLower'], 'kofi_k');
    expect(await reservation('kofi_k'), {'uid': 'u1'});
  });

  test('pseudo déjà pris par un autre compte, casse comprise : PseudoTakenException, rien d\'écrit', () async {
    await db.collection('users').doc('u1').set({});
    await db.collection('users').doc('u2').set({});
    await save('u1', 'Kofi');
    await expectLater(save('u2', 'KOFI'), throwsA(isA<PseudoTakenException>()));
    expect((await user('u2'))!.containsKey('pseudo'), isFalse);
    expect((await reservation('kofi'))!['uid'], 'u1');
  });

  test('re-enregistrer son propre pseudo (ou changer sa casse) est permis', () async {
    await db.collection('users').doc('u1').set({});
    await save('u1', 'Kofi');
    await save('u1', 'kofi');
    expect((await user('u1'))!['pseudo'], 'kofi');
    expect((await reservation('kofi'))!['uid'], 'u1');
  });

  test('changer de pseudo libère l\'ancien', () async {
    await db.collection('users').doc('u1').set({});
    await db.collection('users').doc('u2').set({});
    await save('u1', 'Kofi');
    await save('u1', 'Kingston');
    expect(await reservation('kofi'), isNull);
    expect(await reservation('kingston'), {'uid': 'u1'});
    await save('u2', 'Kofi');
    expect((await user('u2'))!['pseudo'], 'Kofi');
  });

  test('pseudo invalide : ArgumentError avant toute écriture', () async {
    await db.collection('users').doc('u1').set({});
    await expectLater(save('u1', 'Top ca'), throwsArgumentError);
    expect((await user('u1'))!.containsKey('pseudo'), isFalse);
  });

  test('sans pseudo : champs vidés et ancienne réservation libérée', () async {
    await db.collection('users').doc('u1').set({});
    await save('u1', 'Kofi');
    await save('u1', null);
    expect((await user('u1'))!['pseudo'], isNull);
    expect((await user('u1'))!['pseudoLower'], isNull);
    expect(await reservation('kofi'), isNull);
  });
}
