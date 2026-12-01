import 'dart:io';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/event_draft.dart';
import 'package:wineshare_pro/controller/event_submit.dart';
import 'package:wineshare_pro/repository/event_pro_repository.dart';

class _Storage extends MediaStorage {
  final uploaded = <String>[], deleted = <String>[];
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    uploaded.add(path);
    onProgress?.call(1);
    return 'https://cdn/$path';
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

class _FailingRepo extends EventProRepository {
  _FailingRepo() : super(FakeFirebaseFirestore());
  @override
  Future<String> create(Map<String, dynamic> fields, {required EstablishmentModel establishment}) async => throw StateError('hors ligne');
}

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav', city: 'Paris 3e');
final _draft = EventDraft(title: 'Soirée', category: EventCategory.soiree, startAt: DateTime(2030, 1, 1, 19), endAt: DateTime(2030, 1, 1, 22), capacity: '30');

void main() {
  test('l\'avancement de l\'image remonte à l\'écran', () async {
    final seen = <double>[];
    await submitEvent(draft: _draft.copyWith(newImage: File('cover.jpg')), eventId: null, establishment: _est, repo: EventProRepository(FakeFirebaseFirestore()), storage: _Storage(), onProgress: seen.add);
    expect(seen, [1.0]);
  });

  test('création avec image : upload puis document avec l\'URL', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    final id = await submitEvent(draft: _draft.copyWith(newImage: File('cover.jpg')), eventId: null, establishment: _est, repo: EventProRepository(db), storage: storage);
    final data = (await db.collection(FsCollections.events).doc(id).get()).data()!;
    expect(storage.uploaded.single, startsWith('events/le-barav/'));
    expect(data['image'], 'https://cdn/${storage.uploaded.single}');
    expect(data['establishmentName'], 'Le Barav');
  });

  test('écriture en échec : l\'image envoyée est supprimée du Storage, l\'erreur remonte', () async {
    final storage = _Storage();
    await expectLater(
      submitEvent(draft: _draft.copyWith(newImage: File('cover.jpg')), eventId: null, establishment: _est, repo: _FailingRepo(), storage: storage),
      throwsStateError,
    );
    expect(storage.deleted, storage.uploaded);
  });

  test('écran quitté pendant l\'envoi : image supprimée, aucune écriture', () async {
    final db = FakeFirebaseFirestore();
    final storage = _Storage();
    await expectLater(
      submitEvent(draft: _draft.copyWith(newImage: File('cover.jpg')), eventId: null, establishment: _est, repo: EventProRepository(db), storage: storage, stillMounted: () => false),
      throwsA(isA<SubmitCancelled>()),
    );
    expect(storage.deleted, storage.uploaded);
    expect((await db.collection(FsCollections.events).get()).docs, isEmpty);
  });

  test('modification : update par champs, registeredCount intact', () async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.events).doc('e1').set({'title': 'Avant', 'establishmentId': 'le-barav', 'registeredCount': 7});
    await submitEvent(draft: _draft, eventId: 'e1', establishment: _est, repo: EventProRepository(db), storage: _Storage());
    final data = (await db.collection(FsCollections.events).doc('e1').get()).data()!;
    expect(data['title'], 'Soirée');
    expect(data['registeredCount'], 7);
  });
}
