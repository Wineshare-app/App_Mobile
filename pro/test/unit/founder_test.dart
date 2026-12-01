import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/founder_provider.dart';
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/repository/founder_repository.dart';

import '../support/fake_founder_repository.dart';

final _lastDay = DateTime(2026, 12, 31, 23, 59, 59);

/// Conteneur d’un compte `pro-1` dont le serveur [repo] répond au comptage et au statut fondateur.
ProviderContainer _container(FakeFounderRepository repo, {DateTime? now}) {
  final container = ProviderContainer(overrides: [
    myUidProvider.overrideWithValue('pro-1'),
    founderRepositoryProvider.overrideWithValue(repo),
    founderClockProvider.overrideWithValue(() => now ?? _lastDay),
  ]);
  addTearDown(container.dispose);
  return container;
}

/// Laisse le flux du statut et le comptage se résoudre avant de lire.
Future<void> _settle(ProviderContainer container) async {
  await container.read(founderCountProvider.future).then((_) {}, onError: (_) {});
  await Future<void>.delayed(Duration.zero);
}

/// L’offre Fondateur est-elle ouverte ? [alreadyFounder] : le serveur a déjà posé `founder` sur la fiche du compte.
Future<bool> _open({int? founders = 10, DateTime? now, bool alreadyFounder = false}) async {
  final container = _container(FakeFounderRepository(founders, isFounder: alreadyFounder), now: now);
  final sub = container.listen(founderOpenProvider, (_, _) {}); // garde le provider (autoDispose) en vie
  await _settle(container);
  final value = sub.read();
  sub.close();
  return value;
}

void main() {
  test('les 50 premiers établissements, jusqu’au 31 décembre 2026 inclus', () {
    expect(kFounderSeats, 50);
    expect(kFounderOfferEnd, DateTime(2027, 1, 1));
  });

  group('FounderRepository.count', () {
    test('compte les fiches founder == true, sans les lire', () async {
      final db = FakeFirebaseFirestore();
      final col = db.collection(FsCollections.establishments);
      await col.doc('a').set({'name': 'A', 'founder': true});
      await col.doc('b').set({'name': 'B', 'founder': true});
      await col.doc('c').set({'name': 'C', 'founder': false});
      await col.doc('d').set({'name': 'D'});

      expect(await FounderRepository(db).count(), 2);
    });

    test('aucune fiche fondateur : zéro', () async {
      expect(await FounderRepository(FakeFirebaseFirestore()).count(), 0);
    });
  });

  group('FounderRepository.watchIsFounder', () {
    /// Écoute le statut de [uid] ; les valeurs reçues s’accumulent dans la liste rendue.
    List<bool> watch(FirebaseFirestore db, String uid) {
      final seen = <bool>[];
      final sub = FounderRepository(db).watchIsFounder(uid).listen(seen.add);
      addTearDown(sub.cancel);
      return seen;
    }

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 10));

    test('faux sans fiche, puis vrai dès que la fiche du compte porte founder == true, en direct', () async {
      final db = FakeFirebaseFirestore();
      final col = db.collection(FsCollections.establishments);
      final seen = watch(db, 'pro-1');
      await settle();
      expect(seen, [false]);

      await col.doc('a').set({'name': 'A', 'ownerUid': 'pro-1'});
      await settle();
      await col.doc('a').update({'founder': true});
      await settle();

      expect(seen.last, isTrue);
    });

    test('le founder d’une fiche qui n’est pas celle du compte ne compte pas', () async {
      final db = FakeFirebaseFirestore();
      final col = db.collection(FsCollections.establishments);
      await col.doc('a').set({'name': 'A', 'ownerUid': 'pro-1', 'founder': false});
      await col.doc('b').set({'name': 'B', 'ownerUid': 'pro-2', 'founder': true});
      final seen = watch(db, 'pro-1');
      await settle();

      expect(seen, [false]);
    });

    test('founder absent : faux ; founder retiré : repasse à faux', () async {
      final db = FakeFirebaseFirestore();
      final col = db.collection(FsCollections.establishments);
      await col.doc('a').set({'name': 'A', 'ownerUid': 'pro-1'});
      final seen = watch(db, 'pro-1');
      await settle();
      expect(seen, [false]);

      await col.doc('a').update({'founder': true});
      await settle();
      await col.doc('a').update({'founder': false});
      await settle();

      expect(seen.last, isFalse);
      expect(seen, contains(true));
    });
  });

  group('founderOpenProvider', () {
    test('moins de 50 fondateurs, avant le 1er janvier 2027, compte non fondateur : ouverte', () async {
      expect(await _open(founders: 49), isTrue);
    });

    test('50 fondateurs : fermée', () async {
      expect(await _open(founders: 50), isFalse);
    });

    test('le 31 décembre 2026 à 23:59 : encore ouverte ; le 1er janvier 2027 : fermée', () async {
      expect(await _open(now: DateTime(2026, 12, 31, 23, 59, 59)), isTrue);
      expect(await _open(now: DateTime(2027, 1, 1)), isFalse);
    });

    test('compte déjà fondateur : fermée', () async {
      expect(await _open(alreadyFounder: true), isFalse);
    });

    test('comptage en échec : fermée (échec fermé)', () async {
      expect(await _open(founders: null), isFalse);
    });

    test('comptage pas encore revenu : fermée', () async {
      final container = _container(FakeFounderRepository(0));

      expect(container.read(founderOpenProvider), isFalse);
    });

    test('le compte devient fondateur pendant que la page est ouverte : fermée sans recharger', () async {
      final repo = FakeFounderRepository(10);
      final container = _container(repo);
      final sub = container.listen(founderOpenProvider, (_, _) {});
      await _settle(container);
      expect(sub.read(), isTrue);

      repo.setFounder(true);
      await Future<void>.delayed(Duration.zero);

      expect(sub.read(), isFalse);
      sub.close();
    });

    test('hors délai ou déjà fondateur, le comptage n’est même pas demandé', () async {
      var asked = 0;
      final container = ProviderContainer(overrides: [
        founderCountProvider.overrideWith((_) async {
          asked++;
          return 0;
        }),
        founderClockProvider.overrideWithValue(() => DateTime(2027, 1, 1)),
      ]);
      addTearDown(container.dispose);

      container.read(founderOpenProvider);
      expect(asked, 0);
    });
  });

  group('isFounderProvider', () {
    /// Écoute [isFounderProvider] sur un conteneur dont le serveur est [repo] ; les valeurs vues, dans l’ordre.
    Future<(ProviderContainer, List<bool>)> listen(FakeFounderRepository repo, {String? uid = 'pro-1'}) async {
      final container = ProviderContainer(overrides: [
        myUidProvider.overrideWithValue(uid),
        founderRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);
      final seen = <bool>[];
      container.listen(isFounderProvider, (_, next) => seen.add(next), fireImmediately: true);
      await Future<void>.delayed(Duration.zero);
      return (container, seen);
    }

    test('suit le statut en direct : faux pendant le chargement, puis vrai quand le serveur pose founder, faux s’il le retire', () async {
      final repo = FakeFounderRepository(10);
      final (container, seen) = await listen(repo);
      expect(container.read(isFounderProvider), isFalse);

      repo.setFounder(true);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isFounderProvider), isTrue);

      repo.setFounder(false);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isFounderProvider), isFalse);
      expect(seen, [false, true, false]);
    });

    test('déjà fondateur à l’ouverture : vrai dès que le premier état arrive', () async {
      final (container, _) = await listen(FakeFounderRepository(10, isFounder: true));

      expect(container.read(isFounderProvider), isTrue);
    });

    test('flux en erreur : faux (échec fermé)', () async {
      final repo = FakeFounderRepository(10);
      final (container, _) = await listen(repo);

      repo.failStatus(StateError('Firestore injoignable'));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(isFounderProvider), isFalse);
    });

    test('vrai puis erreur : le badge n’est pas conservé', () async {
      final repo = FakeFounderRepository(10, isFounder: true);
      final (container, _) = await listen(repo);
      expect(container.read(isFounderProvider), isTrue);

      repo.failStatus(StateError('droits retirés'));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(isFounderProvider), isFalse);
    });

    test('libère l’écoute du serveur quand plus personne n’écoute (pas d’écoute orpheline, même après une erreur)', () async {
      for (final fail in [false, true]) {
        final repo = FakeFounderRepository(10);
        final container = ProviderContainer(overrides: [
          myUidProvider.overrideWithValue('pro-1'),
          founderRepositoryProvider.overrideWithValue(repo),
        ]);
        addTearDown(container.dispose);
        final sub = container.listen(isFounderProvider, (_, _) {});
        await Future<void>.delayed(Duration.zero);
        expect(repo.watcherCount, 1, reason: 'écoute ouverte (erreur : $fail)');
        if (fail) {
          repo.failStatus(StateError('droits retirés'));
          await Future<void>.delayed(Duration.zero);
        }

        sub.close();
        await Future<void>.delayed(Duration.zero);

        expect(repo.watcherCount, 0, reason: 'écoute libérée (erreur : $fail)');
      }
    });

    test('changement de compte : faux tant que le nouveau compte n’a pas répondu (pas le badge de l’ancien)', () async {
      final uid = StateProvider<String?>((_) => 'pro-1');
      final repo = FakeFounderRepository(10, isFounder: true)..silent.add('pro-2');
      final container = ProviderContainer(overrides: [
        myUidProvider.overrideWith((ref) => ref.watch(uid)),
        founderRepositoryProvider.overrideWithValue(repo),
      ]);
      addTearDown(container.dispose);
      container.listen(isFounderProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(isFounderProvider), isTrue);

      container.read(uid.notifier).state = 'pro-2';
      await Future<void>.delayed(Duration.zero);

      expect(container.read(isFounderProvider), isFalse);
    });

    test('compte non connecté : faux, sans interroger Firestore', () async {
      final (container, _) = await listen(FakeFounderRepository(10, isFounder: true), uid: null);

      expect(container.read(isFounderProvider), isFalse);
    });

    test('ne lit plus le champ founder de la fiche lue une fois', () async {
      final container = ProviderContainer(overrides: [
        myUidProvider.overrideWithValue('pro-1'),
        founderRepositoryProvider.overrideWithValue(FakeFounderRepository(10)),
        myEstablishmentProvider.overrideWith((_) => EstablishmentModel(id: 'le-barav', name: 'Le Barav', founder: true)),
      ]);
      addTearDown(container.dispose);
      final sub = container.listen(isFounderProvider, (_, _) {});
      await container.read(myEstablishmentProvider.future);
      await Future<void>.delayed(Duration.zero);

      expect(sub.read(), isFalse);
      sub.close();
    });
  });
}
