import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/event_pro_repository.dart';

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', city: 'Paris 3e', address: '6 rue Dupuis', partner: true);

Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  await db.collection(FsCollections.events).doc('mien').set({
    'title': 'Soirée dégustation Bordeaux',
    'category': 'soiree',
    'establishmentId': 'le-barav',
    'startAt': Timestamp.fromDate(DateTime(2026, 6, 14, 19)),
    'capacity': 30,
    'registeredCount': 12,
  });
  await db.collection(FsCollections.events).doc('autre').set({
    'title': 'Atelier du concurrent',
    'establishmentId': 'la-cave-d-or',
    'startAt': Timestamp.fromDate(DateTime(2026, 6, 15, 19)),
    'capacity': 10,
    'registeredCount': 3,
  });
  return db;
}

void main() {
  test('watchForEstablishment ne rend que les documents du bon établissement', () async {
    final events = await EventProRepository(await _seed()).watchForEstablishment('le-barav').first;
    expect(events.map((e) => e.id), ['mien']);
  });

  test("watchForEstablishment suit le compteur d'inscrits écrit par les clients", () async {
    final db = await _seed();
    final counts = <int>[];
    final sub = EventProRepository(db).watchForEstablishment('le-barav').listen((l) => counts.add(l.single.registeredCount));
    addTearDown(sub.cancel);
    await Future<void>.delayed(Duration.zero);

    await db.collection(FsCollections.events).doc('mien').update({'registeredCount': FieldValue.increment(1)});
    await Future<void>.delayed(Duration.zero);

    expect(counts, [12, 13]);
  });

  test('updateFields ne touche pas registeredCount', () async {
    final db = await _seed();
    await EventProRepository(db).updateFields('mien', {'title': 'Nouveau titre', 'capacity': 40}, establishmentId: 'le-barav');

    final doc = (await db.collection(FsCollections.events).doc('mien').get()).data()!;
    expect(doc['title'], 'Nouveau titre');
    expect(doc['capacity'], 40);
    expect(doc['registeredCount'], 12);
  });

  test("l'assert lève si on passe registeredCount", () async {
    final repo = EventProRepository(await _seed());
    expect(
      () => repo.updateFields('mien', {'registeredCount': 0}, establishmentId: 'le-barav'),
      throwsA(isA<AssertionError>()),
    );
    expect(() => repo.create({'title': 'x', 'registeredCount': 0}, establishment: _est), throwsA(isA<AssertionError>()));
  });

  test("écrire ou supprimer l'évènement d'un autre établissement est refusé", () async {
    final repo = EventProRepository(await _seed());
    expect(() => repo.updateFields('autre', {'title': 'volé'}, establishmentId: 'le-barav'), throwsA(isA<StateError>()));
    expect(() => repo.delete('autre', establishmentId: 'le-barav'), throwsA(isA<StateError>()));
  });

  test('create écrit establishmentId et un compteur à zéro', () async {
    final db = await _seed();
    final id = await EventProRepository(db).create({'title': 'Nouvel évènement', 'capacity': 20}, establishment: _est);

    final doc = (await db.collection(FsCollections.events).doc(id).get()).data()!;
    expect(doc['establishmentId'], 'le-barav');
    expect(doc['registeredCount'], 0);
  });

  test('create dénormalise la fiche pour l\'app client, gratuit, 0 inscrit', () async {
    final db = FakeFirebaseFirestore();
    final id = await EventProRepository(db).create({'title': 'Nouvel évènement', 'capacity': 20}, establishment: _est);
    final data = (await db.collection(FsCollections.events).doc(id).get()).data()!;
    expect(data['establishmentId'], 'le-barav');
    expect(data['establishmentName'], 'Le Barav');
    expect(data['city'], 'Paris 3e');
    expect(data['address'], '6 rue Dupuis');
    expect(data['partner'], true);
    expect(data['free'], true);
    expect(data['vipCost'], 0);
    expect(data['registeredCount'], 0);
  });

  test('create accepte paidOnSite / onSitePrice et écrit toujours free: true, vipCost: 0', () async {
    final db = FakeFirebaseFirestore();
    final id = await EventProRepository(db).create({'title': 'Payant', 'paidOnSite': true, 'onSitePrice': 12.5}, establishment: _est);
    final data = (await db.collection(FsCollections.events).doc(id).get()).data()!;
    expect(data['paidOnSite'], true);
    expect(data['onSitePrice'], 12.5);
    expect(data['free'], true);
    expect(data['vipCost'], 0);
  });

  test('create et updateFields acceptent registrationUrl (pose, puis effacement par null)', () async {
    final db = FakeFirebaseFirestore();
    final repo = EventProRepository(db);
    final id = await repo.create({'title': 'Lien', 'registrationUrl': 'https://example.com/r'}, establishment: _est);
    expect((await db.collection(FsCollections.events).doc(id).get()).data()!['registrationUrl'], 'https://example.com/r');
    await repo.updateFields(id, {'registrationUrl': null}, establishmentId: 'le-barav');
    final data = (await db.collection(FsCollections.events).doc(id).get()).data()!;
    expect(data.containsKey('registrationUrl'), isTrue);
    expect(data['registrationUrl'], isNull);
  });
}
