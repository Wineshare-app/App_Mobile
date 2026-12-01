import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/event_submit.dart';
import 'package:wineshare_pro/controller/wine_draft.dart';
import 'package:wineshare_pro/controller/wine_submit.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';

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

class _FailingRepo extends WineListRepository {
  _FailingRepo() : super(FakeFirebaseFirestore());
  @override
  Future<String> create(Map<String, dynamic> fields, {required String establishmentId, String? wineId}) async => throw StateError('hors ligne');
}

const _draft = WineDraft(name: 'Margaux', glassPrice: '12', region: 'Bordeaux', country: 'FR');

CollectionReference<Map<String, dynamic>> _list(FakeFirebaseFirestore db) =>
    db.collection(FsCollections.establishments).doc('le-barav').collection(kWineListCollection);

void main() {
  test('ajout avec photo : envoi sous wines/le-barav/, entrée avec l\'URL', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    final id = await submitWine(draft: _draft.copyWith(newImage: File('wine.jpg')), entry: null, establishmentId: 'le-barav', repo: WineListRepository(db), storage: storage);
    final data = (await _list(db).doc(id).get()).data()!;
    expect(storage.uploaded.single, startsWith('wines/le-barav/'));
    expect(data['image'], 'https://cdn/${storage.uploaded.single}');
    expect(data['name'], 'Margaux');
  });

  test('écriture en échec : l\'image envoyée est supprimée du Storage, l\'erreur remonte', () async {
    final storage = _Storage();
    await expectLater(
      submitWine(draft: _draft.copyWith(newImage: File('wine.jpg')), entry: null, establishmentId: 'le-barav', repo: _FailingRepo(), storage: storage),
      throwsStateError,
    );
    expect(storage.uploaded, hasLength(1));
    expect(storage.deleted, storage.uploaded);
  });

  test('écran quitté pendant l\'envoi : image supprimée, aucune entrée', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    await expectLater(
      submitWine(
          draft: _draft.copyWith(newImage: File('wine.jpg')), entry: null, establishmentId: 'le-barav', repo: WineListRepository(db), storage: storage, stillMounted: () => false),
      throwsA(isA<SubmitCancelled>()),
    );
    expect(storage.deleted, storage.uploaded);
    expect((await _list(db).get()).docs, isEmpty);
  });

  test('modification : prix au verre effacé (null), wineId et rank intacts', () async {
    final db = FakeFirebaseFirestore();
    await _list(db).doc('e1').set({'name': 'Margaux', 'wineId': 'w1', 'glassPrice': 12, 'bottlePrice': 60, 'rank': 3});
    const entry = WineEntry(id: 'e1', wineId: 'w1', name: 'Margaux', glassPrice: 12, bottlePrice: 60, rank: 3);
    final id = await submitWine(
      draft: const WineDraft(name: 'Margaux', bottlePrice: '60', region: 'Bordeaux', country: 'FR', wineId: 'w1', isEdit: true),
      entry: entry,
      establishmentId: 'le-barav',
      repo: WineListRepository(db),
      storage: _Storage(),
    );
    final data = (await _list(db).doc('e1').get()).data()!;
    expect(id, 'e1');
    expect(data.containsKey('glassPrice'), isTrue);
    expect(data['glassPrice'], isNull);
    expect(data['bottlePrice'], 60);
    expect(data['wineId'], 'w1');
    expect(data['rank'], 3);
  });
}
