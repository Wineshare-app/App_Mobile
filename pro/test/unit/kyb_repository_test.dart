import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';

/// Doublure de `MediaStorage` : retient chaque `put` (chemin, type) ; `upload` est refusé, il demanderait
/// `getDownloadURL`, que les règles interdisent au pro.
class _Storage extends MediaStorage {
  final puts = <({String path, String contentType, String file})>[];
  Object? failWith;

  @override
  Future<void> put({required String path, required File file, required String contentType}) async {
    if (failWith != null) throw failWith!;
    puts.add((path: path, contentType: contentType, file: file.path));
  }

  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) =>
      throw StateError('upload interdit : getDownloadURL est refusé par les règles');
}

/// Les champs que les règles autorisent le pro à écrire, ni plus ni moins.
const _proKeys = {'lastName', 'firstName', 'companyName', 'identityDocPath', 'kbisDocPath', 'license4DocPath', 'kybStatus', 'submittedAt', 'claimEstablishmentId', 'postalCode'};

void main() {
  late FakeFirebaseFirestore db;
  late _Storage storage;
  late KybRepository repo;

  setUp(() {
    db = FakeFirebaseFirestore();
    storage = _Storage();
    repo = KybRepository(db, storage);
  });

  Future<Map<String, dynamic>?> read(String uid) async => (await db.collection('kyb').doc(uid).get()).data();

  Future<void> submit({
    Map<KybDoc, File>? files,
    bool keepLicense4 = false,
    bool resubmission = false,
    String lastName = '  Dupont ',
    String? claim,
    String? postalCode,
  }) =>
      repo.submit(
        uid: 'u1',
        lastName: lastName,
        firstName: ' Marie',
        companyName: 'Le Barav SAS  ',
        newFiles: files ?? {KybDoc.identity: File('/tmp/cni.pdf'), KybDoc.kbis: File('/tmp/kbis.PNG')},
        keepLicense4: keepLicense4,
        resubmission: resubmission,
        claimEstablishmentId: claim,
        // Première soumission : code postal d'une zone ouverte exigé ; la nouvelle soumission d'un dossier refusé n'en porte pas.
        postalCode: postalCode ?? (resubmission ? null : '75003'),
      );

  group('zone ouverte', () {
    test('première soumission : code postal normalisé, écrit dans le dossier', () async {
      await submit(postalCode: ' 92100 ');
      expect((await read('u1'))!['postalCode'], '92100');
    });

    test('hors zone, mal formé ou absent : refusé, aucune pièce envoyée', () async {
      for (final cp in ['35000', '7500', 'abcde', '']) {
        await expectLater(submit(postalCode: cp), throwsArgumentError, reason: cp);
      }
      await expectLater(
        repo.submit(uid: 'u1', lastName: 'A', firstName: 'B', companyName: 'C', newFiles: {KybDoc.identity: File('/tmp/cni.pdf'), KybDoc.kbis: File('/tmp/kbis.PNG')}),
        throwsArgumentError,
      );
      expect(storage.puts, isEmpty);
      expect(await read('u1'), isNull);
    });

    test('nouvelle soumission sans code postal : acceptée, le champ n’est pas écrit', () async {
      await db.collection('kyb').doc('u1').set({'kybStatus': 'REJECTED', 'license4DocPath': null});
      await submit(resubmission: true, files: const {});
      expect((await read('u1'))!.containsKey('postalCode'), isFalse);
    });

    test('pré-inscription : écrite dans proWaitlist/{uid}, remplaçable ; une zone ouverte ou un code mal formé est refusé', () async {
      await repo.joinWaitlist(uid: 'u1', email: ' pro@example.com ', establishmentName: ' Le Phare ', postalCode: '35000', city: ' Rennes ');
      var d = (await db.collection('proWaitlist').doc('u1').get()).data()!;
      expect((d['email'], d['establishmentName'], d['postalCode'], d['city']), ('pro@example.com', 'Le Phare', '35000', 'Rennes'));
      expect(d['createdAt'], isNotNull);

      await repo.joinWaitlist(uid: 'u1', email: 'pro@example.com', establishmentName: 'Le Phare', postalCode: '29200');
      d = (await db.collection('proWaitlist').doc('u1').get()).data()!;
      expect(d['postalCode'], '29200');

      await expectLater(repo.joinWaitlist(uid: 'u2', email: 'a@b.c', establishmentName: 'X', postalCode: '75003'), throwsArgumentError);
      await expectLater(repo.joinWaitlist(uid: 'u2', email: 'a@b.c', establishmentName: 'X', postalCode: '35'), throwsArgumentError);
      expect((await db.collection('proWaitlist').doc('u2').get()).exists, isFalse);
    });
  });

  group('récupérer mon établissement', () {
    test('la fiche demandée est écrite dans le dossier ; sans demande, le champ vaut null', () async {
      await submit(claim: 'est1');
      expect((await read('u1'))!['claimEstablishmentId'], 'est1');
      await db.collection('kyb').doc('u1').delete();
      await submit();
      expect((await read('u1'))!['claimEstablishmentId'], isNull);
    });

    test('claimable : seules les fiches sans propriétaire (champ absent, nul ou vide), triées par nom', () async {
      await db.collection('establishments').doc('a').set({'name': 'Zeta'});
      await db.collection('establishments').doc('b').set({'name': 'alpha', 'ownerUid': null});
      await db.collection('establishments').doc('c').set({'name': 'Prise', 'ownerUid': 'u9'});
      await db.collection('establishments').doc('d').set({'name': 'Mu', 'ownerUid': ''});
      await db.collection('establishments').doc('e').set({'name': '   '});
      final ids = (await repo.claimable()).map((e) => e.id).toList();
      expect(ids, ['b', 'd', 'a']);
    });

    test('establishmentName : le nom, ou null pour une fiche absente', () async {
      await db.collection('establishments').doc('a').set({'name': 'Le Barav'});
      expect(await repo.establishmentName('a'), 'Le Barav');
      expect(await repo.establishmentName('absente'), isNull);
    });
  });

  group('première soumission', () {
    test('envoie les pièces à leurs chemins exacts, avec leur contentType', () async {
      await submit(files: {
        KybDoc.identity: File('/tmp/cni.pdf'),
        KybDoc.kbis: File('/tmp/kbis.PNG'),
        KybDoc.license4: File('/tmp/licence.jpeg'),
      });

      expect(storage.puts.map((p) => (p.path, p.contentType)), unorderedEquals([
        ('kyb/u1/identity', 'application/pdf'),
        ('kyb/u1/kbis', 'image/png'),
        ('kyb/u1/license4', 'image/jpeg'),
      ]));
    });

    test('écrit le dossier avec exactement les champs du pro, rognés, en PENDING', () async {
      await submit();

      final data = (await read('u1'))!;
      expect(data.keys.toSet(), _proKeys);
      expect(data['lastName'], 'Dupont');
      expect(data['firstName'], 'Marie');
      expect(data['companyName'], 'Le Barav SAS');
      expect(data['identityDocPath'], 'kyb/u1/identity');
      expect(data['kbisDocPath'], 'kyb/u1/kbis');
      expect(data['kybStatus'], 'PENDING');
      expect(data['submittedAt'], isA<Timestamp>());
    });

    test('sans licence IV : license4DocPath est null et rien n’est envoyé pour elle', () async {
      await submit();

      expect((await read('u1'))!['license4DocPath'], isNull);
      expect(storage.puts.map((p) => p.path), isNot(contains('kyb/u1/license4')));
    });

    test('avec licence IV : son chemin est écrit', () async {
      await submit(files: {
        KybDoc.identity: File('/tmp/cni.pdf'),
        KybDoc.kbis: File('/tmp/kbis.pdf'),
        KybDoc.license4: File('/tmp/licence.pdf'),
      });

      expect((await read('u1'))!['license4DocPath'], 'kyb/u1/license4');
    });

    test('n’écrit ni statut de revue, ni motif, ni drapeau de reprise', () async {
      await submit();

      final data = (await read('u1'))!;
      for (final k in ['rejectionReason', 'reviewedAt', 'reviewedBy', 'migrated']) {
        expect(data.containsKey(k), isFalse, reason: k);
      }
    });

    test('envoi en échec : l’erreur remonte et aucun dossier n’est écrit', () async {
      storage.failWith = StateError('réseau');

      await expectLater(submit(), throwsStateError);

      expect(await read('u1'), isNull);
    });

    test('type de fichier refusé : ArgumentError, rien n’est envoyé ni écrit', () async {
      await expectLater(
        submit(files: {KybDoc.identity: File('/tmp/cni.pdf'), KybDoc.kbis: File('/tmp/kbis.heic')}),
        throwsArgumentError,
      );

      expect(storage.puts, isEmpty);
      expect(await read('u1'), isNull);
    });

    test('pièce d’identité ou KBIS manquant : ArgumentError, rien n’est envoyé ni écrit', () async {
      await expectLater(submit(files: {KybDoc.identity: File('/tmp/cni.pdf')}), throwsArgumentError);

      expect(storage.puts, isEmpty);
      expect(await read('u1'), isNull);
    });
  });

  group('nouvelle soumission (dossier refusé)', () {
    setUp(() async {
      await db.collection('kyb').doc('u1').set({
        'lastName': 'Ancien',
        'firstName': 'Nom',
        'companyName': 'Ancienne SAS',
        'identityDocPath': 'kyb/u1/identity',
        'kbisDocPath': 'kyb/u1/kbis',
        'license4DocPath': 'kyb/u1/license4',
        'kybStatus': 'REJECTED',
        'rejectionReason': 'KBIS illisible',
        'submittedAt': Timestamp.fromDate(DateTime(2026, 10, 1)),
        'reviewedAt': Timestamp.fromDate(DateTime(2026, 10, 2)),
        'reviewedBy': 'admin1',
      });
    });

    test('update : repasse en PENDING et laisse motif, reviewedAt et reviewedBy intacts', () async {
      await submit(resubmission: true, files: {KybDoc.kbis: File('/tmp/nouveau-kbis.pdf')}, keepLicense4: true);

      final data = (await read('u1'))!;
      expect(data['kybStatus'], 'PENDING');
      expect(data['lastName'], 'Dupont');
      expect(data['companyName'], 'Le Barav SAS');
      expect(data['rejectionReason'], 'KBIS illisible');
      expect(data['reviewedBy'], 'admin1');
      expect(data['reviewedAt'], Timestamp.fromDate(DateTime(2026, 10, 2)));
      expect((data['submittedAt'] as Timestamp).toDate().isAfter(DateTime(2026, 10, 2)), isTrue);
    });

    test('pièces conservées : seules les pièces remplacées sont envoyées, les chemins restent', () async {
      await submit(resubmission: true, files: {KybDoc.kbis: File('/tmp/nouveau-kbis.pdf')}, keepLicense4: true);

      expect(storage.puts.map((p) => p.path), ['kyb/u1/kbis']);
      final data = (await read('u1'))!;
      expect(data['identityDocPath'], 'kyb/u1/identity');
      expect(data['kbisDocPath'], 'kyb/u1/kbis');
      expect(data['license4DocPath'], 'kyb/u1/license4');
    });

    test('licence IV retirée (ni conservée ni remplacée) : license4DocPath devient null', () async {
      await submit(resubmission: true, files: const {});

      expect(storage.puts, isEmpty);
      expect((await read('u1'))!['license4DocPath'], isNull);
    });

    test('licence IV remplacée : nouvel envoi et chemin écrit', () async {
      await submit(resubmission: true, files: {KybDoc.license4: File('/tmp/licence2.png')});

      expect(storage.puts.map((p) => (p.path, p.contentType)), [('kyb/u1/license4', 'image/png')]);
      expect((await read('u1'))!['license4DocPath'], 'kyb/u1/license4');
    });

    test('un update n’a que les champs du pro', () async {
      await submit(resubmission: true, files: const {}, keepLicense4: true);

      final data = (await read('u1'))!;
      expect(data.keys.toSet(), {..._proKeys.difference({'postalCode'}), 'rejectionReason', 'reviewedAt', 'reviewedBy'});
    });

    test('sans dossier existant, un update lève (jamais un set qui créerait le dossier)', () async {
      await db.collection('kyb').doc('u1').delete();

      await expectLater(submit(resubmission: true, files: const {}), throwsA(anything));

      expect(await read('u1'), isNull);
    });
  });

  group('lecture', () {
    test('fetch : null sans dossier, sinon le dossier', () async {
      expect(await repo.fetch('u1'), isNull);

      await submit();
      final d = (await repo.fetch('u1'))!;
      expect(d.status, KybStatus.pending);
      expect(d.companyName, 'Le Barav SAS');
      expect(d.sentDocs, {KybDoc.identity, KybDoc.kbis});
    });

    test('watch : null sans dossier, puis suit le dossier en temps réel', () async {
      final seen = <KybStatus?>[];
      final sub = repo.watch('u1').listen((d) => seen.add(d?.status));
      await Future<void>.delayed(Duration.zero);

      await submit();
      await db.collection('kyb').doc('u1').update({'kybStatus': 'APPROVED'});
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(seen, [null, KybStatus.pending, KybStatus.approved]);
    });

    test('le dossier d’un autre pro n’est jamais lu', () async {
      await submit();

      expect(await repo.fetch('u2'), isNull);
    });
  });
}
