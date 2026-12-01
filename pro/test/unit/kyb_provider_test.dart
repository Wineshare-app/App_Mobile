import 'dart:async';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';

Map<String, dynamic> _doc(String company, String status, {String? reason}) => {
      'lastName': 'Dupont',
      'firstName': 'Marie',
      'companyName': company,
      'identityDocPath': 'kyb/x/identity',
      'kbisDocPath': 'kyb/x/kbis',
      'license4DocPath': null,
      'kybStatus': status,
      'rejectionReason': reason,
    };

void main() {
  late FakeFirebaseFirestore db;
  late StreamController<String?> auth;
  late ProviderContainer container;
  late List<AsyncValue<KybDossier?>> seen;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('kyb').doc('u1').set(_doc('Bar de u1', 'REJECTED', reason: 'Motif privé de u1'));
    await db.collection('kyb').doc('u2').set(_doc('Bar de u2', 'PENDING'));
    auth = StreamController<String?>.broadcast();
    container = ProviderContainer(overrides: [
      kybUidProvider.overrideWith((_) => auth.stream),
      kybRepositoryProvider.overrideWithValue(KybRepository(db, MediaStorage())),
    ]);
    seen = [];
    container.listen(kybDossierProvider, (_, next) => seen.add(next), fireImmediately: true);
  });

  tearDown(() async {
    container.dispose();
    await auth.close();
  });

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Firebase Auth rejoue l'utilisateur courant à chaque abonné ; le flux de test, lui, ne le fait pas : l'abonné
  /// doit exister avant l'envoi.
  Future<void> signIn(String? uid) async {
    await settle();
    auth.add(uid);
    await settle();
  }

  test('tant que l’uid n’est pas connu : chargement, pas un dossier absent', () async {
    await settle();

    expect(seen.last.isLoading, isTrue);
    expect(seen.last.hasValue, isFalse);
  });

  test('suit le dossier du compte connecté', () async {
    await signIn('u1');

    final d = seen.last.valueOrNull!;
    expect(d.companyName, 'Bar de u1');
    expect(d.status, KybStatus.rejected);
    expect(d.rejectionReason, 'Motif privé de u1');
  });

  test('hors connexion (uid null) : aucun dossier', () async {
    await signIn(null);

    expect(seen.last.hasValue, isTrue);
    expect(seen.last.valueOrNull, isNull);
  });

  test('compte sans dossier : null', () async {
    await signIn('u3');

    expect(seen.last.hasValue, isTrue);
    expect(seen.last.valueOrNull, isNull);
  });

  test('un autre compte connecté ensuite ne voit jamais le dossier ni le motif du précédent', () async {
    await signIn('u1');
    seen.clear();

    await signIn(null); // déconnexion
    await signIn('u2'); // un autre pro se connecte sur le même appareil

    // Riverpod garde la valeur précédente DANS l'état de chargement (`valueOrNull`) : les écrans lisent via
    // `when` / `isLoading`, jamais une valeur en cours de rechargement.
    final loaded = seen.where((v) => !v.isLoading);
    expect(loaded.map((v) => v.valueOrNull?.rejectionReason), everyElement(isNull));
    expect(loaded.map((v) => v.valueOrNull?.companyName), [null, 'Bar de u2']);
    expect(seen.last.valueOrNull!.companyName, 'Bar de u2');
    expect(seen.last.valueOrNull!.rejectionReason, isNull);
  });

  test('suit les changements du dossier en temps réel', () async {
    await signIn('u2');
    expect(seen.last.valueOrNull!.status, KybStatus.pending);

    await db.collection('kyb').doc('u2').update({'kybStatus': 'APPROVED'});
    await settle();

    expect(seen.last.valueOrNull!.status, KybStatus.approved);
  });
}
