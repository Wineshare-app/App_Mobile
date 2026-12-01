import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';
import 'package:wineshare_pro/routes/kyb_guard.dart';

/// Routeur espion : retient les `replaceNamed` (le reste de l'API n'est pas utilisé).
class _SpyRouter implements StackRouter {
  final replaced = <String>[];
  @override
  Future<T?> replaceNamed<T extends Object?>(String path, {bool includePrefixMatches = false, OnNavigationFailure? onFailure}) async {
    replaced.add(path);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Dépôt dont la lecture échoue (hors ligne, règle refusée).
class _FailingRepository extends KybRepository {
  _FailingRepository(super.db, super.storage);
  @override
  Future<Never> fetch(String uid) async => throw StateError('unavailable');
}

void main() {
  late FakeFirebaseFirestore db;
  late _SpyRouter router;

  setUp(() {
    db = FakeFirebaseFirestore();
    router = _SpyRouter();
  });

  Future<bool?> run(KybGuard guard) async {
    final done = Completer<bool>();
    final route = RouteMatch(name: 'AppRoute', segments: const ['app'], path: 'app', stringMatch: 'app', key: const ValueKey('app'));
    guard.onNavigation(NavigationResolver(router, done, route), router);
    // Résolu (navigation poursuivie) ou redirigé : on attend que la garde ait fini dans les deux cas.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return done.isCompleted ? await done.future : null;
  }

  KybGuard guard({String? uid = 'u1', KybRepository? repository}) =>
      KybGuard(repository: repository ?? KybRepository(db, MediaStorage()), currentUid: () => uid);

  Future<void> setStatus(String status) => db.collection('kyb').doc('u1').set({'lastName': 'D', 'kybStatus': status});

  test('APPROVED : la navigation continue', () async {
    await setStatus('APPROVED');

    expect(await run(guard()), isTrue);
    expect(router.replaced, isEmpty);
  });

  for (final status in ['PENDING', 'REJECTED', 'DONE']) {
    test('$status : redirigé vers la page kyb, navigation non poursuivie', () async {
      await setStatus(status);

      expect(await run(guard()), isNull);
      expect(router.replaced, ['kyb']);
    });
  }

  test('aucun dossier : redirigé vers kyb', () async {
    expect(await run(guard()), isNull);
    expect(router.replaced, ['kyb']);
  });

  test('le dossier d’un autre compte ne compte pas', () async {
    await db.collection('kyb').doc('u2').set({'kybStatus': 'APPROVED'});

    expect(await run(guard()), isNull);
    expect(router.replaced, ['kyb']);
  });

  test('erreur de lecture : attrapée, redirigé vers kyb', () async {
    expect(await run(guard(repository: _FailingRepository(db, MediaStorage()))), isNull);
    expect(router.replaced, ['kyb']);
  });

  test('aucun compte connecté : redirigé vers kyb, sans lecture', () async {
    await setStatus('APPROVED');

    expect(await run(guard(uid: null)), isNull);
    expect(router.replaced, ['kyb']);
  });
}
