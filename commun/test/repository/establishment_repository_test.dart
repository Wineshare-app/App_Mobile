import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const barav = EstablishmentModel(id: 'le-barav', name: 'Le Barav', lat: 48.8656, lng: 2.3644, rating: 4.2, reviewsCount: 86);
const cave = EstablishmentModel(id: 'la-cave-d-or', name: "La Cave d'Or", lat: 48.8649, lng: 2.3703, rating: 5, reviewsCount: 12);
const noGeo = EstablishmentModel(id: 'x', name: 'X');

void main() {
  late FakeFirebaseFirestore db;
  late EstablishmentRepository repo;
  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = EstablishmentRepository(db);
    await db.collection('establishments').doc('le-barav').set({'name': 'Le Barav', 'location': {'lat': 48.8656, 'lng': 2.3644}, 'rating': 4.2, 'reviewsCount': 86});
    await db.collection('establishments').doc('bad').set({'noName': true});
  });

  // Une promotion écrite par l'app pro porte ses dates : la fiche ne montre que l'offre en cours (ticket « Promotions »).
  group('promotionFor : l\'offre en cours', () {
    final now = DateTime(2026, 10, 21, 12);
    Timestamp ts(DateTime d) => Timestamp.fromDate(d);
    Future<void> promo(String id, Map<String, dynamic> data, {String est = 'le-barav'}) =>
        db.collection('promotions').doc(id).set({'title': id, 'establishmentId': est, ...data});

    test('aucune offre : null', () async {
      expect(await repo.promotionFor('le-barav', now: now), isNull);
    });

    test('expirée ou pas encore commencée : pas « en cours »', () async {
      await promo('expiree', {'validUntil': ts(DateTime(2026, 6, 30, 23, 59, 59))});
      await promo('programmee', {'startAt': ts(DateTime(2026, 11, 1)), 'validUntil': ts(DateTime(2026, 11, 30))});
      expect(await repo.promotionFor('le-barav', now: now), isNull);
    });

    test('l\'offre en cours est trouvée parmi les autres, avec son seuil d\'achat', () async {
      await promo('expiree', {'validUntil': ts(DateTime(2026, 6, 30))});
      await promo('programmee', {'startAt': ts(DateTime(2026, 11, 1))});
      await promo('en-cours', {'startAt': ts(DateTime(2026, 10, 1)), 'validUntil': ts(DateTime(2026, 10, 31, 23, 59, 59)), 'minPurchase': 50});
      final p = await repo.promotionFor('le-barav', now: now);
      expect(p!.id, 'en-cours');
      expect(p.minPurchase, 50);
    });

    test('plusieurs en cours : celle qui finit le plus tôt ; sans fin en dernier', () async {
      await promo('sans-fin', {});
      await promo('tard', {'validUntil': ts(DateTime(2026, 12, 31))});
      await promo('bientot', {'validUntil': ts(DateTime(2026, 10, 25))});
      expect((await repo.promotionFor('le-barav', now: now))!.id, 'bientot');
    });

    test('documents du seed, sans aucune date : en cours', () async {
      await promo('seed', {'badge': '2+1', 'validityLabel': 'Ce week-end uniquement'});
      expect((await repo.promotionFor('le-barav', now: now))!.id, 'seed');
    });

    test('un document illisible est ignoré, l\'autre sert ; les autres établissements aussi', () async {
      await db.collection('promotions').doc('casse').set({'establishmentId': 'le-barav'}); // sans titre
      await promo('ailleurs', {}, est: 'la-cave-d-or');
      await promo('bon', {});
      expect((await repo.promotionFor('le-barav', now: now))!.id, 'bon');
    });
  });

  test('fetchAll : lit et ignore les docs mal formés', () async {
    final all = await repo.fetchAll();
    expect(all.map((e) => e.id), ['le-barav']);
  });

  test('nearest : le plus proche sous maxMeters, sinon null ; ignore les sans coordonnées', () {
    final hit = repo.nearest([noGeo, cave, barav], lat: 48.8658, lng: 2.3645);
    expect(hit!.$1.id, 'le-barav');
    expect(hit.$2, lessThan(50));
    expect(repo.nearest([barav, cave], lat: 48.90, lng: 2.40), isNull);
    expect(repo.nearest([barav], lat: 48.8658, lng: 2.3645, maxMeters: 10), isNull);
  });

  test('byOwner : la fiche du pro, null s\'il n\'en a pas', () async {
    expect(await repo.byOwner('pro-1'), isNull);
    final id = await repo.create({'name': 'Le Barav', 'visible': true}, ownerUid: 'pro-1');
    final mine = await repo.byOwner('pro-1');
    expect(mine!.id, id);
    expect(mine.ownerUid, 'pro-1');
    expect(mine.visible, true);
    expect(await repo.byOwner('pro-2'), isNull);
  });

  test('updateFields : laisse rating/reviewsCount/partner intacts', () async {
    await db.collection('establishments').doc('le-barav').update({'partner': true});
    await repo.updateFields('le-barav', {'name': 'Le Barav bis', 'tags': ['Terrasse'], 'visible': true});
    final e = (await db.collection('establishments').doc('le-barav').get()).data()!;
    expect(e['name'], 'Le Barav bis');
    expect(e['tags'], ['Terrasse']);
    expect(e['rating'], 4.2);
    expect(e['reviewsCount'], 86);
    expect(e['partner'], true);
    expect(e['location'], {'lat': 48.8656, 'lng': 2.3644}); // ni location ni lat/lng touchés
  });

  test('liste blanche : un agrégat lève au lieu d\'être écrit', () {
    expect(() => repo.updateFields('le-barav', {'rating': 5}), throwsA(isA<AssertionError>()));
    expect(() => repo.updateFields('le-barav', {'reviewsCount': 0}), throwsA(isA<AssertionError>()));
    expect(() => repo.updateFields('le-barav', {'partner': true}), throwsA(isA<AssertionError>()));
    expect(() => repo.updateFields('le-barav', {'lat': 0.0}), throwsA(isA<AssertionError>()));
    expect(repo.create({'rating': 5}, ownerUid: 'pro-1'), throwsA(isA<AssertionError>()));
  });

  test('location : acceptée en map {lat, lng} par updateFields et create, lat/lng à plat refusés', () async {
    await repo.updateFields('le-barav', {'address': '12 rue Oberkampf', 'location': {'lat': 48.8651, 'lng': 2.3799}});
    final e = (await db.collection('establishments').doc('le-barav').get()).data()!;
    expect(e['location'], {'lat': 48.8651, 'lng': 2.3799});
    expect(e['rating'], 4.2); // les agrégats restent hors liste blanche
    final id = await repo.create({'name': 'Neuf', 'location': {'lat': 45.764, 'lng': 4.8357}}, ownerUid: 'pro-1');
    expect((await db.collection('establishments').doc(id).get()).data()!['location'], {'lat': 45.764, 'lng': 4.8357});
    expect(() => repo.updateFields('le-barav', {'lat': 1.0, 'lng': 2.0}), throwsA(isA<AssertionError>()));
    expect(() => repo.updateFields('le-barav', {'lng': 2.0}), throwsA(isA<AssertionError>()));
    expect(repo.create({'name': 'X', 'lat': 1.0}, ownerUid: 'pro-1'), throwsA(isA<AssertionError>()));
  });

  test('department et country : vides par défaut, acceptés par updateFields et par create, lus par le modèle', () async {
    final before = (await repo.fetchById('le-barav'))!;
    expect([before.department, before.country], ['', '']);

    await repo.updateFields('le-barav', {'department': 'Paris', 'country': 'France'});
    final updated = (await repo.fetchById('le-barav'))!;
    expect([updated.department, updated.country], ['Paris', 'France']);

    final id = await repo.create({'name': 'Neuve', 'department': 'Rhône', 'country': 'France'}, ownerUid: 'pro-9');
    final created = (await repo.fetchById(id))!;
    expect([created.department, created.country], ['Rhône', 'France']);
  });
}
