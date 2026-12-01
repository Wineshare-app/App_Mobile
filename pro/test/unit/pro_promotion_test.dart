import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';

/// Document réel du seed (`WineShare-server/tool/seed/data.mjs`) : ni `discountType`, ni
/// `discountValue`, ni `minPurchase`, ni `startAt`, et deux champs que `PromotionModel` de `commun`
/// ne déclare pas (`establishmentName`, `city`).
const _seedDoc = {
  'title': '-30% sur les vins nature',
  'badge': '-30%',
  'establishmentId': 'le-barav',
  'establishmentName': 'Le Barav',
  'city': 'Paris 3e',
  'validityLabel': "Valable jusqu'au 30 juin",
  'description': 'Profitez de -30% sur toute notre sélection de vins nature.',
  'image': 'https://example.com/promo-nature.jpg',
};

void main() {
  test('aller-retour des champs', () {
    final start = DateTime(2026, 6, 1, 9);
    final end = DateTime(2026, 6, 30, 23, 59);
    final p = ProPromotion.fromMap('promo-1', {
      'title': '10 € sur les vins nature',
      'discountType': 'amount',
      'discountValue': 10,
      'minPurchase': 25,
      'startAt': Timestamp.fromDate(start),
      'validUntil': Timestamp.fromDate(end),
      'description': '10 € de réduction dès 25 € d\'achat.',
      'image': 'https://example.com/promo-10.jpg',
      'establishmentId': 'le-barav',
    });

    expect(p.id, 'promo-1');
    expect(p.title, '10 € sur les vins nature');
    expect(p.discountType, PromoDiscountType.amount);
    expect(p.discountValue, 10);
    expect(p.minPurchase, 25);
    expect(p.startAt, start);
    expect(p.validUntil, end);
    expect(p.description, '10 € de réduction dès 25 € d\'achat.');
    expect(p.image, 'https://example.com/promo-10.jpg');
    expect(p.establishmentId, 'le-barav');

    // Une relecture de ce qui a été écrit rend le même document.
    expect(ProPromotion.fromMap('promo-1', p.toFields()).toFields(), p.toFields());
  });

  test('toFields ne porte ni id ni establishmentId', () {
    final fields = ProPromotion.fromMap('promo-1', _seedDoc).toFields();
    expect(fields.containsKey('id'), isFalse);
    expect(fields.containsKey('establishmentId'), isFalse);
    // Et rien qui écraserait les champs du seed absents du modèle.
    expect(fields.containsKey('establishmentName'), isFalse);
    expect(fields.containsKey('city'), isFalse);
  });

  test('badge dérivé pour les 3 types', () {
    ProPromotion of(String type, double value) => ProPromotion.fromMap('x', {'discountType': type, 'discountValue': value});
    expect(of('percent', 30).badge, '-30%');
    expect(of('amount', 10).badge, '10 €');
    expect(of('twoPlusOne', 0).badge, '2+1');
    // Document du seed : pas de `discountType`, donc rien à dériver — on retombe sur le badge
    // STOCKÉ, sinon sa pastille rouge resterait vide à l'écran alors que la donnée existe.
    expect(ProPromotion.fromMap('x', _seedDoc).badge, '-30%');
    // Ni type ni badge stocké : rien à afficher, et surtout pas de pastille vide.
    expect(ProPromotion.fromMap('x', const {'title': 'x'}).badge, '');
  });

  test('validityLabel dérivé de validUntil', () {
    final year = DateTime.now().year;
    String labelFor(DateTime d) => ProPromotion(validUntil: d).validityLabel;
    expect(labelFor(DateTime(year, 6, 30)), "Valable jusqu'au 30 juin");
    expect(labelFor(DateTime(year, 7, 1)), "Valable jusqu'au 1er juillet");
    expect(labelFor(DateTime(year + 1, 7, 1)), "Valable jusqu'au 1er juillet ${year + 1}");
    expect(const ProPromotion().validityLabel, '');
  });

  test('statut dérivé des dates', () {
    final p = ProPromotion(startAt: DateTime(2026, 6, 1), validUntil: DateTime(2026, 6, 30));
    expect(p.status(DateTime(2026, 5, 20)), PromoStatus.scheduled);
    expect(p.status(DateTime(2026, 6, 15)), PromoStatus.active);
    expect(p.status(DateTime(2026, 7, 1)), PromoStatus.expired);
    // Sans dates : active, jamais « programmée » pour l'éternité.
    expect(const ProPromotion().status(DateTime(2026, 6, 15)), PromoStatus.active);
    // Les 3 promotions du seed sont expirées aujourd'hui.
    expect(ProPromotion.fromMap('x', {..._seedDoc, 'validUntil': Timestamp.fromDate(DateTime(2026, 6, 30))}).status(DateTime(2026, 9, 22)),
        PromoStatus.expired);
  });

  test('document du seed incomplet : lu sans exception', () {
    final p = ProPromotion.fromMap('promo-30-vins-nature', _seedDoc);
    expect(p.discountType, PromoDiscountType.unknown);
    expect(p.discountValue, 0);
    expect(p.minPurchase, 0);
    expect(p.startAt, isNull);
    expect(p.validUntil, isNull);
    expect(p.title, '-30% sur les vins nature');

    // Document vide, et champs du mauvais type : aucune exception, des valeurs par défaut.
    expect(ProPromotion.fromMap('vide', const {}).title, '');
    final bad = ProPromotion.fromMap('bad', const {'title': 42, 'discountValue': 'abc', 'validUntil': 'hier', 'image': ''});
    expect(bad.title, '');
    expect(bad.discountValue, 0);
    expect(bad.validUntil, isNull);
    expect(bad.image, isNull);
  });
}
