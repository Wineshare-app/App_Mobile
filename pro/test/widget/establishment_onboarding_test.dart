import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement, pour charger les vrais libellés.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/provider/messages_provider.dart' show userRepositoryProvider;
import 'package:wineshare_pro/repository/address_suggester.dart';
import 'package:wineshare_pro/view/page/establishment/establishment_onboarding_page.dart';

import '../support/fake_address_locator.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// `MediaStorage` sans Firebase : l'inscription n'envoie aucune photo dans ces tests.
class _NoStorage extends MediaStorage {}

const _barav = EstablishmentModel(
  id: 'le-barav',
  name: 'Le Barav',
  type: kEstTypeBar,
  description: 'Bar à vin nature',
  address: '6 rue Charles-François Dupuis',
  tags: ['Tranquille'],
);

/// Un compte tout juste inscrit : les deux documents que `markProfilCompleted` met à jour existent, à `false`.
Future<FakeFirebaseFirestore> _db() async {
  final db = FakeFirebaseFirestore();
  await db.collection('users').doc('u1').set({'profilCompleted': false});
  await db.collection('users').doc('u1').collection('metadata').doc('security').set({'profilCompleted': false});
  return db;
}

Future<bool> _completed(FakeFirebaseFirestore db) async {
  final user = (await db.collection('users').doc('u1').get()).data()?['profilCompleted'];
  final security = (await db.collection('users').doc('u1').collection('metadata').doc('security').get()).data()?['profilCompleted'];
  return user == true && security == true;
}

ProviderContainer? _container;

/// [premium] : le compte qui s'inscrit n'est pas abonné, c'est le cas par défaut.
Widget _host(FakeFirebaseFirestore db, {EstablishmentModel? existing, required VoidCallback onFinished, bool premium = false, bool live = false}) => ProviderScope(
      overrides: [
        isPremiumProvider.overrideWithValue(premium),
        currentUidProvider.overrideWithValue('u1'),
        // [live] : relit la base comme le vrai fournisseur (`byOwner`), pour voir une fiche créée pendant l'inscription.
        myEstablishmentProvider.overrideWith((ref) async => live ? ref.watch(establishmentRepositoryProvider).byOwner('u1') : existing),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
        userRepositoryProvider.overrideWithValue(UserRepository(db)),
        mediaStorageProvider.overrideWithValue(_NoStorage()),
        addressLocatorProvider.overrideWithValue(FakeAddressLocator()),
        addressSuggesterProvider.overrideWithValue(AddressSuggester(transport: (_) async => '{"features": []}')),
      ],
      child: Consumer(builder: (context, ref, _) {
        _container = ProviderScope.containerOf(context);
        return MaterialApp(builder: EasyLoading.init(), home: EstablishmentOnboardingPage(onFinished: onFinished));
      }),
    );

/// Laisse partir les futurs (lecture de la fiche, écritures factices) sans `pumpAndSettle` : le spinner de chargement ne s'arrête pas.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

EstablishmentFormController get _c => _container!.read(establishmentFormControllerProvider.notifier);

void _fillValidForm({bool withTags = true}) {
  _c
    ..setType(kEstTypeBar)
    ..setName('Chez Léa')
    ..setDescription('Cave et bar à vin')
    ..setAddress('12 rue des Lilas, Paris');
  if (withTags) _c.setTags(['Tranquille']);
}

void main() {
  setUpAll(_loadFr);
  tearDown(() => _container = null);

  testWidgets('un pro sans fiche voit « Mon établissement » sans Passer ; Continuer ne fait rien tant que la fiche est incomplète', (tester) async {
    final db = await _db();
    await tester.pumpWidget(_host(db, onFinished: () {}));
    await _settle(tester);

    expect(find.text('Mon établissement'), findsOneWidget);
    expect(find.text('Passer'), findsNothing);
    expect(find.text('Informations générales'), findsOneWidget);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.text('Établissement visible'), findsNothing, reason: 'Continuer reste inactif : la fiche est vide');
  });

  testWidgets('Continuer, fiche valide : ouvre les horaires, puis crée la fiche et termine', (tester) async {
    final db = await _db();
    var finished = 0;
    await tester.pumpWidget(_host(db, onFinished: () => finished++));
    await _settle(tester);
    _fillValidForm();
    await _settle(tester);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.text('Établissement visible'), findsOneWidget, reason: 'deuxième étape : horaires et visibilité');
    expect(finished, 0, reason: 'rien n\'est écrit à la première étape');
    expect((await db.collection('establishments').get()).docs, isEmpty);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);

    final docs = (await db.collection('establishments').get()).docs;
    expect(docs, hasLength(1));
    expect(docs.single.data()['ownerUid'], 'u1');
    expect(docs.single.data()['name'], 'Chez Léa');
    expect(finished, 1);
    expect(await _completed(db), isTrue);
  });

  testWidgets('la fiche créée à l\'inscription est relue avant l\'ouverture de l\'app (sinon « Complétez d\'abord votre fiche »)', (tester) async {
    final db = await _db();
    var finished = 0;
    await tester.pumpWidget(_host(db, live: true, onFinished: () => finished++));
    await _settle(tester);
    expect(_container!.read(myEstablishmentProvider).valueOrNull, isNull, reason: 'avant la création : pas de fiche');
    _fillValidForm();
    await _settle(tester);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    await tester.tap(find.text('Continuer'));
    await _settle(tester);

    expect(_container!.read(myEstablishmentProvider).valueOrNull?.name, 'Chez Léa', reason: 'le shell doit lire la fiche créée, pas le null d\'avant');
    expect(finished, 1, reason: 'une seule ouverture : pas de boucle avec l\'écouteur');
  });

  testWidgets('inscription (non abonné) : les tags sont facultatifs, la fiche créée sans tag peut être visible', (tester) async {
    final db = await _db();
    var finished = 0;
    await tester.pumpWidget(_host(db, onFinished: () => finished++));
    await _settle(tester);
    _fillValidForm(withTags: false);
    _c.setVisible(true);
    await _settle(tester);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.text('Établissement visible'), findsOneWidget, reason: 'Continuer est actif sans tag pour un non-abonné');

    await tester.tap(find.text('Continuer'));
    await _settle(tester);

    final doc = (await db.collection('establishments').get()).docs.single.data();
    expect(doc['tags'] ?? const <String>[], isEmpty, reason: 'le champ est absent : `EstablishmentModel` le lit comme une liste vide');
    expect(doc['visible'], isTrue, reason: 'sans tag possible, la fiche ne doit pas être forcée invisible');
    expect(finished, 1);
  });

  testWidgets('inscription (abonné) : Continuer reste inactif tant qu\'aucun tag n\'est posé', (tester) async {
    final db = await _db();
    await tester.pumpWidget(_host(db, premium: true, onFinished: () {}));
    await _settle(tester);
    _fillValidForm(withTags: false);
    await _settle(tester);

    await tester.tap(find.text('Continuer'));
    await _settle(tester);
    expect(find.text('Établissement visible'), findsNothing, reason: 'règle inchangée pour un abonné : au moins un tag');
  });

  testWidgets('un pro qui a déjà une fiche n\'est pas arrêté : profil complété, rien d\'écrit', (tester) async {
    final db = await _db();
    var finished = 0;
    await tester.pumpWidget(_host(db, existing: _barav, onFinished: () => finished++));
    await _settle(tester);

    expect(finished, 1);
    expect(await _completed(db), isTrue);
    expect((await db.collection('establishments').get()).docs, isEmpty);
  });
}
