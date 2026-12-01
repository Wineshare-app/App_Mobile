import 'dart:io';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/event_submit.dart' show SubmitCancelled;
import 'package:wineshare_pro/controller/promo_draft.dart';
import 'package:wineshare_pro/controller/promo_submit.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';
import 'package:wineshare_pro/repository/promotion_pro_repository.dart';

class _Storage extends MediaStorage {
  final uploaded = <String>[], deleted = <String>[];
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    uploaded.add(path);
    return 'https://cdn/$path';
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class _FailingRepo extends PromotionProRepository {
  _FailingRepo() : super(FakeFirebaseFirestore());
  @override
  Future<String> create(Map<String, dynamic> fields, {required String establishmentId}) async => throw StateError('hors ligne');
}

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', city: 'Paris 3e');
final _draft = PromoDraft(title: '-30% sur les vins nature', type: PromoDiscountType.percent, value: '30', startAt: DateTime(2030, 1, 1), validUntil: DateTime(2030, 1, 31));

void main() {
  test('création avec image : upload puis document avec l\'URL et le badge dérivé', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    final id = await submitPromotion(draft: _draft.copyWith(newImage: File('cover.jpg')), promotionId: null, establishment: _est, repo: PromotionProRepository(db), storage: storage);
    final data = (await db.collection(FsCollections.promotions).doc(id).get()).data()!;
    expect(storage.uploaded.single, startsWith('promotions/le-barav/'));
    expect(data['image'], 'https://cdn/${storage.uploaded.single}');
    expect(data['establishmentId'], 'le-barav');
    expect(data['badge'], '-30%');
  });

  test('écriture en échec : l\'image envoyée est supprimée du Storage, l\'erreur remonte', () async {
    final storage = _Storage();
    await expectLater(
      submitPromotion(draft: _draft.copyWith(newImage: File('cover.jpg')), promotionId: null, establishment: _est, repo: _FailingRepo(), storage: storage),
      throwsStateError,
    );
    expect(storage.deleted, storage.uploaded);
  });

  test('écran quitté pendant l\'envoi : image supprimée, aucune écriture', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    await expectLater(
      submitPromotion(draft: _draft.copyWith(newImage: File('cover.jpg')), promotionId: null, establishment: _est, repo: PromotionProRepository(db), storage: storage, stillMounted: () => false),
      throwsA(isA<SubmitCancelled>()),
    );
    expect(storage.deleted, storage.uploaded);
    expect((await db.collection(FsCollections.promotions).get()).docs, isEmpty);
  });

  test('modification : update par champs, establishmentName intact', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.promotions).doc('p1').set({'title': 'Avant', 'establishmentId': 'le-barav', 'establishmentName': 'Le Barav'});
    await submitPromotion(draft: _draft, promotionId: 'p1', establishment: _est, repo: PromotionProRepository(db), storage: _Storage());
    final data = (await db.collection(FsCollections.promotions).doc('p1').get()).data()!;
    expect(data['title'], '-30% sur les vins nature');
    expect(data['establishmentName'], 'Le Barav');
  });
}
