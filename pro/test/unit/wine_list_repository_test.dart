import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';

CollectionReference<Map<String, dynamic>> _list(FakeFirebaseFirestore db) =>
    db.collection(FsCollections.establishments).doc('le-barav').collection('wineList');

/// Lot dont le commit n'aboutit jamais : Firestore hors ligne attend le serveur.
class _HangingBatch implements WriteBatch {
  @override
  Future<void> commit() => Completer<void>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => null; // set / update / delete : sans effet
}

class _HangingDb extends FakeFirebaseFirestore {
  @override
  WriteBatch batch() => _HangingBatch();
}

void main() {
  test('création liée à un vin du catalogue : arrayUnion, entrée en fin de carte', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.wines).doc('margaux').set({'name': 'Margaux', 'establishmentIds': ['la-cave-d-or']});
    await _list(db).doc('old').set({'name': 'Vieux', 'rank': 4});
    final repo = WineListRepository(db);
    final id = await repo.create({'name': 'Margaux', 'region': 'Bordeaux, France', 'glassPrice': 12}, establishmentId: 'le-barav', wineId: 'margaux');
    final entry = (await _list(db).doc(id).get()).data()!;
    expect(entry['wineId'], 'margaux');
    expect(entry['rank'], 5);
    expect((await db.collection(FsCollections.wines).doc('margaux').get()).data()!['establishmentIds'], containsAll(['la-cave-d-or', 'le-barav']));
  });

  test('création d\'un vin inconnu : vin du catalogue SANS prix, entrée avec prix', () async {
    final db = FakeFirebaseFirestore();
    final id = await WineListRepository(db).create({'name': 'Chianti', 'region': 'Toscane, Italie', 'country': 'IT', 'bottlePrice': 30}, establishmentId: 'le-barav');
    final entry = (await _list(db).doc(id).get()).data()!;
    expect(entry['rank'], 0);
    final wine = (await db.collection(FsCollections.wines).doc(entry['wineId'] as String).get()).data()!;
    expect(wine['name'], 'Chianti');
    expect(wine['establishmentIds'], ['le-barav']);
    expect(wine.containsKey('bottlePrice'), isFalse);
  });

  test('liste blanche : un champ interdit lève', () async {
    final repo = WineListRepository(FakeFirebaseFirestore());
    expect(() => repo.updateFields('le-barav', 'x', {'wineId': 'autre'}), throwsA(isA<AssertionError>()));
  });

  test('réordonnancement en un batch, flux trié par rank', () async {
    final db = FakeFirebaseFirestore();
    for (final (id, rank) in [('a', 0), ('b', 1), ('c', 2)]) {
      await _list(db).doc(id).set({'name': id, 'rank': rank});
    }
    final repo = WineListRepository(db);
    await repo.reorder('le-barav', ['c', 'a', 'b']);
    final entries = await repo.watch('le-barav').first;
    expect(entries.map((e) => e.id), ['c', 'a', 'b']);
    expect(entries.map((e) => e.rank), [0, 1, 2]);
  });

  test('suppression : arrayRemove, sauf si une autre entrée pointe sur le même vin', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.wines).doc('margaux').set({'name': 'Margaux', 'establishmentIds': ['le-barav', 'la-cave-d-or']});
    await _list(db).doc('e1').set({'name': 'Margaux', 'wineId': 'margaux', 'rank': 0});
    await _list(db).doc('e2').set({'name': 'Margaux magnum', 'wineId': 'margaux', 'rank': 1});
    final repo = WineListRepository(db);
    final entries = await repo.list('le-barav');
    await repo.delete('le-barav', entries.first);
    expect((await db.collection(FsCollections.wines).doc('margaux').get()).data()!['establishmentIds'], contains('le-barav'));
    await repo.delete('le-barav', (await repo.list('le-barav')).single);
    expect((await db.collection(FsCollections.wines).doc('margaux').get()).data()!['establishmentIds'], ['la-cave-d-or']);
    expect(await repo.list('le-barav'), isEmpty);
  });

  group('createMany', () {
    Map<String, dynamic> f(String n) => {'name': n, 'region': 'Bordeaux, France', 'country': 'FR', 'glassPrice': 9, 'bottlePrice': null};

    test('rangs à la suite d\'une carte existante, progression dans l\'ordre', () async {
      final db = FakeFirebaseFirestore();
      await _list(db).doc('old').set({'name': 'Vieux', 'rank': 4});
      final done = <int>[];
      await WineListRepository(db).createMany([f('A'), f('B'), f('C')], establishmentId: 'le-barav', onProgress: done.add);
      final entries = await WineListRepository(db).list('le-barav');
      expect(entries.map((e) => (e.name, e.rank)), [('Vieux', 4), ('A', 5), ('B', 6), ('C', 7)]);
      expect(done, [1, 2, 3]);
    });

    test('carte vide : rangs depuis 0, un vin de catalogue par ligne avec establishmentIds', () async {
      final db = FakeFirebaseFirestore();
      await WineListRepository(db).createMany([f('A'), f('B')], establishmentId: 'le-barav');
      final entries = await WineListRepository(db).list('le-barav');
      expect(entries.map((e) => e.rank), [0, 1]);
      final wines = (await db.collection(FsCollections.wines).get()).docs;
      expect(wines, hasLength(2));
      expect(wines.map((w) => w.id), unorderedEquals(entries.map((e) => e.wineId)));
      expect(wines.every((w) => (w.data()['establishmentIds'] as List).single == 'le-barav'), isTrue);
      expect(wines.every((w) => !w.data().containsKey('glassPrice')), isTrue);
    });

    test('liste vide : aucune écriture', () async {
      final db = FakeFirebaseFirestore();
      await WineListRepository(db).createMany([], establishmentId: 'le-barav');
      expect((await db.collection(FsCollections.wines).get()).docs, isEmpty);
      expect(await _list(db).get().then((s) => s.docs), isEmpty);
    });

    test('commit qui n\'aboutit pas : WineImportInterrupted(done: 1), l\'écriture en file compte comme faite', () async {
      final done = <int>[];
      await expectLater(
        WineListRepository(_HangingDb()).createMany([f('A'), f('B')], establishmentId: 'le-barav', onProgress: done.add, commitTimeout: const Duration(milliseconds: 20)),
        throwsA(isA<WineImportInterrupted>().having((e) => e.done, 'done', 1).having((e) => e.cause, 'cause', isA<TimeoutException>())),
      );
      expect(done, isEmpty);
    });

    test('échec au vin i : WineImportInterrupted(done: i), les précédents restent écrits', () async {
      final db = FakeFirebaseFirestore();
      final done = <int>[];
      final bad = {...f('B'), 'wineId': 'interdit'}; // champ hors liste blanche : lève au vin 1
      await expectLater(
        WineListRepository(db).createMany([f('A'), bad, f('C')], establishmentId: 'le-barav', onProgress: done.add),
        throwsA(isA<WineImportInterrupted>().having((e) => e.done, 'done', 1)),
      );
      expect(done, [1]);
      expect((await WineListRepository(db).list('le-barav')).map((e) => e.name), ['A']);
    });
  });
}
