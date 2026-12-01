import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late EventRepository repo;

  Future<void> seedEvent({String id = 'e1', int capacity = 30, int registered = 22, bool free = false, int vipCost = 50}) =>
      db.collection(FsCollections.events).doc(id).set({
        'title': 'Soirée dégustation Bordeaux',
        'category': 'soiree',
        'establishmentName': 'Le Barav',
        'city': 'Paris 3e',
        'startAt': Timestamp.fromDate(DateTime(2026, 6, 14, 19)),
        'endAt': Timestamp.fromDate(DateTime(2026, 6, 14, 22)),
        'capacity': capacity, 'registeredCount': registered,
        'partner': true, 'vipCost': vipCost, 'free': free,
      });

  Future<void> seedUser({int points = 320}) =>
      db.collection(FsCollections.users).doc('u1').set({'userData': {'vipPoints': points, 'city': 'Lyon'}});

  Future<int> registered(String id) async =>
      ((await db.collection(FsCollections.events).doc(id).get()).data()!['registeredCount'] as num).toInt();
  Future<int> points() async =>
      (((await db.collection(FsCollections.users).doc('u1').get()).data()!['userData'] as Map)['vipPoints'] as num).toInt();

  setUp(() {
    db = FakeFirebaseFirestore();
    repo = EventRepository(db);
  });

  test('participation payante : débite les points, incrémente les inscrits, écrit la réservation', () async {
    await seedEvent();
    await seedUser();
    expect(await repo.join(eventId: 'e1', uid: 'u1'), isNull);
    expect(await points(), 270); // 320 → 270, comme la maquette
    expect(await registered('e1'), 23);
    final r = (await db.collection(FsCollections.users).doc('u1').collection(FsCollections.reservations).doc('e1').get()).data()!;
    expect(r['eventId'], 'e1');
    expect(r['vipCost'], 50);
  });

  test('solde insuffisant : refus, rien n\'est écrit', () async {
    await seedEvent();
    await seedUser(points: 20);
    expect(await repo.join(eventId: 'e1', uid: 'u1'), JoinFailure.notEnoughPoints);
    expect(await points(), 20);
    expect(await registered('e1'), 22);
  });

  test('événement complet : refus', () async {
    await seedEvent(capacity: 30, registered: 30);
    await seedUser();
    expect(await repo.join(eventId: 'e1', uid: 'u1'), JoinFailure.full);
    expect(await points(), 320);
  });

  test('déjà inscrit : refus, pas de double débit', () async {
    await seedEvent();
    await seedUser();
    expect(await repo.join(eventId: 'e1', uid: 'u1'), isNull);
    expect(await repo.join(eventId: 'e1', uid: 'u1'), JoinFailure.alreadyJoined);
    expect(await points(), 270);
    expect(await registered('e1'), 23);
  });

  test('événement gratuit : aucun débit, le champ userData survit', () async {
    await seedEvent(free: true, vipCost: 0);
    await seedUser();
    expect(await repo.join(eventId: 'e1', uid: 'u1'), isNull);
    expect(await points(), 320);
    expect(await registered('e1'), 23);
    // Le merge ne doit pas écraser les autres champs de userData.
    expect(((await db.collection(FsCollections.users).doc('u1').get()).data()!['userData'] as Map)['city'], 'Lyon');
  });

  test('événement inexistant : refus', () async {
    await seedUser();
    expect(await repo.join(eventId: 'ghost', uid: 'u1'), JoinFailure.missing);
  });

  test('watchMyReservations remonte les ids', () async {
    await seedEvent();
    await seedUser();
    await repo.join(eventId: 'e1', uid: 'u1');
    expect(await repo.watchMyReservations('u1').first, {'e1'});
  });

  test('watchAll : suit les modifications et écarte un document illisible', () async {
    await seedEvent();
    await db.collection(FsCollections.events).doc('casse').set({'title': 42});
    final seen = <List<String>>[];
    final sub = repo.watchAll().listen((l) => seen.add([for (final e in l) '${e.id}:${e.registeredCount}']));
    await Future<void>.delayed(Duration.zero);
    await db.collection(FsCollections.events).doc('e1').update({'registeredCount': 25});
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(seen.first, ['e1:22']);
    expect(seen.last, ['e1:25']);
  });
}
