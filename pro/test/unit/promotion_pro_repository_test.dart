import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/repository/promotion_pro_repository.dart';

/// Deux documents du seed (sans `discountType` ni `startAt`) et celui d'un concurrent.
Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  await db.collection(FsCollections.promotions).doc('promo-30').set({
    'title': '-30% sur les vins nature',
    'badge': '-30%',
    'establishmentId': 'le-barav',
    'establishmentName': 'Le Barav',
    'city': 'Paris 3e',
    'validUntil': Timestamp.fromDate(DateTime(2026, 6, 30)),
    'validityLabel': "Valable jusqu'au 30 juin",
  });
  await db.collection(FsCollections.promotions).doc('promo-10').set({
    'title': '10 € sur les vins nature',
    'badge': '-10€',
    'establishmentId': 'le-barav',
    'establishmentName': 'Le Barav',
    'city': 'Paris 3e',
    'validUntil': Timestamp.fromDate(DateTime(2026, 7, 1)),
    'validityLabel': "Valable jusqu'au 1er juillet",
  });
  await db.collection(FsCollections.promotions).doc('promo-concurrent').set({
    'title': '2 bouteilles achetées = 1 offerte',
    'establishmentId': 'la-cave-d-or',
  });
  return db;
}

void main() {
  test('forEstablishment rend les documents du seed, qui n\'ont pas de startAt', () async {
    final promotions = await PromotionProRepository(await _seed()).forEstablishment('le-barav');
    // Un orderBy('startAt') dans la requête les aurait tous retirés.
    expect(promotions.map((p) => p.id), ['promo-30', 'promo-10']);
  });

  test('updateFields n\'efface ni establishmentName, ni city, ni establishmentId', () async {
    final db = await _seed();
    await PromotionProRepository(db).updateFields(
      'promo-30',
      const ProPromotion(title: 'Nouveau titre', discountType: PromoDiscountType.percent, discountValue: 20).toFields(),
      establishmentId: 'le-barav',
    );
    final data = (await db.collection(FsCollections.promotions).doc('promo-30').get()).data()!;
    expect(data['title'], 'Nouveau titre');
    expect(data['badge'], '-20%');
    expect(data['establishmentName'], 'Le Barav');
    expect(data['city'], 'Paris 3e');
    expect(data['establishmentId'], 'le-barav');
    // Le coeur de la règle : un update partiel ne doit pas vider ce que l'appelant n'a pas renseigné.
    expect(data['validUntil'], isNotNull, reason: 'validUntil effacé — la fiche client perd sa ligne de validité');
    expect(data['validityLabel'], isNotEmpty, reason: 'validityLabel effacé');
  });

  test('l\'assert lève sur un champ hors liste blanche', () async {
    final repo = PromotionProRepository(await _seed());
    expect(() => repo.updateFields('promo-30', {'establishmentId': 'la-cave-d-or'}, establishmentId: 'le-barav'), throwsA(isA<AssertionError>()));
    expect(() => repo.updateFields('promo-30', {'city': 'Lyon'}, establishmentId: 'le-barav'), throwsA(isA<AssertionError>()));
  });

  test('écrire ou supprimer la promotion d\'un autre établissement est refusé', () async {
    final repo = PromotionProRepository(await _seed());
    expect(() => repo.updateFields('promo-concurrent', {'title': 'Détournée'}, establishmentId: 'le-barav'), throwsA(isA<StateError>()));
    expect(() => repo.delete('promo-concurrent', establishmentId: 'le-barav'), throwsA(isA<StateError>()));
  });

  test('create écrit establishmentId', () async {
    final db = await _seed();
    final id = await PromotionProRepository(db).create(
      const ProPromotion(title: 'Happy hour', discountType: PromoDiscountType.twoPlusOne).toFields(),
      establishmentId: 'le-barav',
    );
    final data = (await db.collection(FsCollections.promotions).doc(id).get()).data()!;
    expect(data['establishmentId'], 'le-barav');
    expect(data['badge'], '2+1');
  });
}
