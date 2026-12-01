import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EstablishmentModel lit le layout du seed (location{lat,lng}, images[])', () {
    final e = EstablishmentModel.fromJson({
      'id': 'le-barav', 'name': 'Le Barav', 'city': 'Paris 3e', 'address': '6 rue Dupuis', 'location': {'lat': 48.8656, 'lng': 2.3644},
      'images': ['https://x/y.jpg'], 'partner': true, 'rating': 4.2, 'reviewsCount': 86,
      'type': 'bar', 'tags': ['Tranquille', 'Terrasse'], 'description': 'Bar à vin du Marais.', 'openUntil': '22h',
      'contactEmail': 'contact@exemple.fr', 'contactPhone': '+33100000000',
    });
    expect(e.lat, 48.8656);
    expect(e.thumbnailUrl, 'https://x/y.jpg');
    expect(e.tags, ['Tranquille', 'Terrasse']);
    expect(e.openUntil, '22h');
    expect(e.hasContact, true);
    expect(e.toPostSnapshot().name, 'Le Barav');
    expect(e.toPostSnapshot().lng, 2.3644);
    final bare = EstablishmentModel.fromJson({'id': 'x', 'name': 'X'});
    expect(bare.thumbnailUrl, isNull);
    // Champs éditoriaux absents (établissement pas encore renseigné côté pro) : la fiche doit se dégrader, pas planter.
    expect(bare.tags, isEmpty);
    expect(bare.description, '');
    expect(bare.hasContact, false);
  });
  test('EstablishmentModel : aller-retour JSON des champs pro et document legacy sans aucun champ neuf', () {
    const e = EstablishmentModel(
      id: 'le-barav', name: 'Le Barav', ownerUid: 'pro-1', type: 'Bar à vin', city: 'Paris 3e',
      address: '6 rue Dupuis', postalCode: '75003', region: 'Île-de-France',
      tags: ['Tranquille', 'Terrasse'], description: 'Bar à vin du Marais.',
      images: ['https://x/y.jpg'], logoUrl: 'https://x/logo.jpg', visible: true, nameNormalized: 'le barav',
      openingHours: {'mon': {'closed': false, 'open': 1080, 'close': 1440}, 'sun': {'closed': true}},
      partner: true, rating: 4.2, reviewsCount: 86,
    );
    expect(EstablishmentModel.fromJson(e.toJson()), e);
    // openingHours reste un Map brut : il ressort tel qu'il est entré, y compris `close: 1440` (minuit).
    expect(EstablishmentModel.fromJson(e.toJson()).openingHours['mon']['close'], 1440);

    // Document seedé avant l'app pro : aucun des champs neufs, aucune exception, défauts sûrs.
    final legacy = EstablishmentModel.fromJson({
      'id': 'la-cave', 'name': "La Cave d'Or", 'city': 'Paris', 'location': {'lat': 48.86, 'lng': 2.37},
      'rating': 5, 'reviewsCount': 12, 'partner': true,
    });
    expect(legacy.ownerUid, isNull);
    expect(legacy.logoUrl, isNull);
    expect(legacy.postalCode, '');
    expect(legacy.region, '');
    expect(legacy.visible, false);
    expect(legacy.nameNormalized, '');
    expect(legacy.openingHours, isEmpty);
    expect(legacy.rating, 5);
  });

  test('catalogue de tags : 16 entrées figées, sans doublon, maximum 4', () {
    expect(kEstablishmentTags, hasLength(16));
    expect(kEstablishmentTags.toSet(), hasLength(16));
    expect(kEstablishmentTags, contains('Petite restauration'));
    expect(kEstablishmentTags, isNot(contains('Restauration'))); // renommage tranché le 22/09
    expect(kMaxEstablishmentTags, 4);
  });

  test('WineModel lit le layout du seed', () {
    final w = WineModel.fromJson({'id': 'm', 'name': 'Château Margaux Millésime 2018', 'region': 'Bordeaux, France', 'appellation': 'Margaux AOC', 'image': 'i', 'establishmentIds': ['le-barav'], 'bottlePrice': 12});
    expect(w.establishmentIds, ['le-barav']);
    expect(w.bottlePrice, 12);
    expect(w.glassPrice, isNull);
    expect(w.origin, 'Bordeaux, France · Margaux AOC');
    final bare = WineModel.fromJson({'id': 'x', 'name': 'X'});
    expect(bare.establishmentIds, isEmpty);
    expect(bare.origin, '');
  });

  test('PromotionModel lit le layout du seed', () {
    final p = PromotionModel.fromJson({
      'id': 'promo-30-vins-nature', 'title': '-30% sur les vins nature', 'badge': '-30%',
      'establishmentId': 'le-barav', 'validityLabel': 'Valable jusqu\'au 30 juin', 'image': 'i',
    });
    expect(p.badge, '-30%');
    expect(p.validityLabel, 'Valable jusqu\'au 30 juin');
    expect(PromotionModel.fromJson({'id': 'x', 'title': 'X'}).badge, '');
  });
  test('PromotionModel : seuil d\'achat et dates (Timestamp) lus ; absents = 0 et null (documents du seed)', () {
    final p = PromotionModel.fromJson({
      'id': 'p', 'title': 'T', 'minPurchase': 50,
      'startAt': Timestamp.fromDate(DateTime(2026, 10, 1)), 'validUntil': Timestamp.fromDate(DateTime(2026, 10, 31, 23, 59, 59)),
    });
    expect(p.minPurchase, 50.0);
    expect(p.startAt, DateTime(2026, 10, 1));
    expect(p.validUntil, DateTime(2026, 10, 31, 23, 59, 59));
    expect(PromotionModel.fromJson({'id': 'x', 'title': 'X', 'minPurchase': 12.5}).minPurchase, 12.5);
    final bare = PromotionModel.fromJson({'id': 'x', 'title': 'X'});
    expect(bare.minPurchase, 0);
    expect(bare.startAt, isNull);
    expect(bare.validUntil, isNull);
  });
  test('PromotionModel.isActiveAt : bornes incluses ; sans date, toujours en cours', () {
    final p = PromotionModel(id: 'p', title: 'T', startAt: DateTime(2026, 10, 1), validUntil: DateTime(2026, 10, 31, 23, 59, 59));
    expect(p.isActiveAt(DateTime(2026, 9, 30, 23, 59, 59)), false);
    expect(p.isActiveAt(DateTime(2026, 10, 1)), true);
    expect(p.isActiveAt(DateTime(2026, 10, 31, 23, 59, 59)), true);
    expect(p.isActiveAt(DateTime(2026, 11, 1)), false);
    expect(const PromotionModel(id: 'seed', title: 'S').isActiveAt(DateTime(2030)), true);
    expect(PromotionModel(id: 'a', title: 'A', validUntil: DateTime(2026, 6, 30)).isActiveAt(DateTime(2026, 10, 21)), false);
    expect(PromotionModel(id: 'b', title: 'B', startAt: DateTime(2027)).isActiveAt(DateTime(2026, 10, 21)), false);
  });
  test('EstablishmentModel : premium vient du serveur (webhook), faux par défaut', () {
    expect(EstablishmentModel.fromJson({'id': 'x', 'name': 'X'}).premium, false);
    expect(EstablishmentModel.fromJson({'id': 'x', 'name': 'X', 'premium': true}).premium, true);
  });
  test('EstablishmentModel : founder vient du serveur (webhook), faux par défaut', () {
    expect(EstablishmentModel.fromJson({'id': 'x', 'name': 'X'}).founder, false);
    expect(EstablishmentModel.fromJson({'id': 'x', 'name': 'X', 'founder': true}).founder, true);
  });
}
