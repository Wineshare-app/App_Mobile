import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `wine_form_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_import_page.dart';

void _loadFr() => Localization.load(const Locale('fr', 'FR'), translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>));

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');
const _head = 'Intitulé;Prix au verre;Prix bouteille;Région;Pays;Appellation';

PickedCsv _csv(String name, String body) => (name: name, bytes: utf8.encode(body));

/// Dépôt qui écrit les [writes] premiers vins (1 par défaut), puis s'interrompt une fois ; la reprise écrit le reste.
class _FlakyRepo extends WineListRepository {
  _FlakyRepo(super.db, {this.writes = 1});
  final int writes;
  bool fail = true;

  @override
  Future<void> createMany(List<Map<String, dynamic>> fieldsList, {required String establishmentId, void Function(int done)? onProgress, Duration commitTimeout = kWineImportCommitTimeout}) async {
    if (!fail) return super.createMany(fieldsList, establishmentId: establishmentId, onProgress: onProgress);
    fail = false;
    await super.createMany(fieldsList.take(writes).toList(), establishmentId: establishmentId, onProgress: onProgress);
    throw WineImportInterrupted(writes, 'réseau');
  }
}

/// Dépôt dont l'import dure tant que [gate] n'est pas ouvert : un vin est déjà annoncé écrit.
class _SlowRepo extends WineListRepository {
  _SlowRepo(super.db);
  final gate = Completer<void>();
  int calls = 0;

  @override
  Future<void> createMany(List<Map<String, dynamic>> fieldsList, {required String establishmentId, void Function(int done)? onProgress, Duration commitTimeout = kWineImportCommitTimeout}) async {
    calls++;
    onProgress?.call(1);
    await gate.future;
    return super.createMany(fieldsList, establishmentId: establishmentId, onProgress: onProgress);
  }
}

/// [picked] : ce que renvoie le sélecteur (`null` = annulé) ; [shared] compte les partages du modèle.
Widget _host(FakeFirebaseFirestore db, {PickedCsv? picked, List<Rect?>? shared, EstablishmentModel? est = _est, WineListRepository? repo}) => ProviderScope(
  overrides: [
    myEstablishmentProvider.overrideWith((_) => est),
    wineListRepositoryProvider.overrideWithValue(repo ?? WineListRepository(db)),
    wineCsvPickerProvider.overrideWithValue(() async => picked),
    wineTemplateSharerProvider.overrideWithValue((origin) async => shared?.add(origin)),
  ],
  child: MaterialApp(
    builder: EasyLoading.init(),
    home: Builder(
      builder:
          (context) =>
              Scaffold(body: Center(child: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WineImportPage())), child: const Text('ouvrir')))),
    ),
  ),
);

Future<void> _open(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

/// Laisse partir le toast d'EasyLoading (minuterie de 2 s, puis fondu) : il resterait devant l'écran du test suivant.
Future<void> _flushToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester) async {
  await tester.tap(find.text('Appuyez pour choisir un fichier'));
  await tester.pumpAndSettle();
}

bool _importEnabled(WidgetTester tester) => tester.widget<Button>(find.widgetWithText(Button, 'Importer vos vins')).enabled;

Future<QuerySnapshot<Map<String, dynamic>>> _entries(FakeFirebaseFirestore db) => db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').orderBy('rank').get();

void main() {
  setUpAll(_loadFr);

  testWidgets('état initial : textes du modèle, de la zone et du tutoriel, import inactif', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore()));

    expect(find.text('Importer votre carte'), findsOneWidget);
    expect(find.text('Télécharger le fichier modèle'), findsOneWidget);
    expect(find.text('Appuyez pour choisir un fichier'), findsOneWidget);
    expect(find.text('Fichier .csv au format du modèle'), findsOneWidget);
    expect(find.text('Pas le bon format ?'), findsOneWidget);
    expect(find.text('Téléchargez le fichier modèle'), findsOneWidget);
    expect(find.text('Importez le fichier obtenu'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });

  testWidgets('fichier valide : nom et compte affichés, import actif', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore(), picked: _csv('carte.csv', '$_head\nMargaux;;60;Bordeaux;;\nChianti;9;;Toscane;IT;')));
    await _pick(tester);

    expect(find.text('carte.csv'), findsOneWidget);
    expect(find.text('2 vins prêts à importer'), findsOneWidget);
    expect(_importEnabled(tester), isTrue);
  });

  testWidgets('fichier refusé : message sous le nom, import inactif', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore(), picked: _csv('mauvais.csv', 'Intitulé;Pays\nMargaux;FR')));
    await _pick(tester);

    expect(find.text('mauvais.csv'), findsOneWidget);
    expect(find.text('Colonnes manquantes : Prix au verre, Prix bouteille, Région.'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });

  testWidgets('fichier trop gros (non lu) : message dédié', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore(), picked: (name: 'gros.csv', bytes: null)));
    await _pick(tester);

    expect(find.text('Ce fichier dépasse 1 Mo.'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });

  testWidgets('lignes en défaut : sept lignes, cinq citées puis « et 2 autres », import inactif', (tester) async {
    final rows = [for (var i = 0; i < 7; i++) ';;60;Bordeaux;;'].join('\n');
    await _open(tester, _host(FakeFirebaseFirestore(), picked: _csv('trous.csv', '$_head\n$rows')));
    await _pick(tester);

    expect(find.text('Ligne 2 : intitulé manquant.'), findsOneWidget);
    expect(find.text('Ligne 6 : intitulé manquant.'), findsOneWidget);
    expect(find.text('Ligne 7 : intitulé manquant.'), findsNothing);
    expect(find.text('et 2 autres lignes à corriger.'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });

  testWidgets('import : entrées écrites dans l\'ordre, toast, retour à l\'écran précédent', (tester) async {
    final db = FakeFirebaseFirestore();
    await _open(tester, _host(db, picked: _csv('carte.csv', '$_head\nMargaux;;60;Bordeaux;;\nChianti;9;;Toscane;IT;')));
    await _pick(tester);

    await tester.tap(find.text('Importer vos vins'));
    await tester.pumpAndSettle();

    final docs = (await _entries(db)).docs;
    expect([for (final d in docs) d['name']], ['Margaux', 'Chianti']);
    expect([for (final d in docs) d['rank']], [0, 1]);
    expect(find.text('ouvrir'), findsOneWidget);
    expect(find.text('2 vins importés'), findsOneWidget);
    await _flushToast(tester);
  });

  testWidgets('import interrompu : message, reste à importer, la reprise n\'écrit que le reste', (tester) async {
    final db = FakeFirebaseFirestore();
    await _open(tester, _host(db, repo: _FlakyRepo(db), picked: _csv('carte.csv', '$_head\nMargaux;;60;Bordeaux;;\nChianti;9;;Toscane;IT;')));
    await _pick(tester);

    await tester.tap(find.text('Importer vos vins'));
    await tester.pumpAndSettle();
    expect(find.text('Import interrompu : 1 vin importé sur 2. Vérifiez votre connexion, puis appuyez de nouveau sur le bouton pour reprendre.'), findsOneWidget);
    expect(find.text('1 vin reste à importer'), findsOneWidget);
    expect(find.text('Importer vos vins'), findsOneWidget); // toujours sur l'écran
    await _flushToast(tester);

    await tester.tap(find.text('Importer vos vins'));
    await tester.pumpAndSettle();
    expect([for (final d in (await _entries(db)).docs) d['name']], ['Margaux', 'Chianti']);
    expect(find.text('ouvrir'), findsOneWidget);
    await _flushToast(tester);
  });

  testWidgets('bouton du modèle : le partage est appelé', (tester) async {
    final shared = <Rect?>[];
    await _open(tester, _host(FakeFirebaseFirestore(), shared: shared));

    await tester.tap(find.text('Télécharger le fichier modèle'));
    await tester.pump();

    expect(shared, hasLength(1));
    expect(shared.single, isNotNull); // ancre de la feuille de partage (obligatoire sur iPad)
  });

  for (final (writes, text) in [
    (0, 'Import interrompu : aucun vin importé sur 3. Vérifiez votre connexion, puis appuyez de nouveau sur le bouton pour reprendre.'),
    (2, 'Import interrompu : 2 vins importés sur 3. Vérifiez votre connexion, puis appuyez de nouveau sur le bouton pour reprendre.'),
  ]) {
    testWidgets('import interrompu après $writes vin(s) : message au pluriel', (tester) async {
      final db = FakeFirebaseFirestore();
      await _open(tester, _host(db, repo: _FlakyRepo(db, writes: writes), picked: _csv('carte.csv', '$_head\nA;1;;X\nB;1;;X\nC;1;;X')));
      await _pick(tester);
      await tester.tap(find.text('Importer vos vins'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      await _flushToast(tester);
    });
  }

  group('pendant l\'import', () {
    const csv = '$_head\nMargaux;;60;Bordeaux;;\nChianti;9;;Toscane;IT;';

    Future<_SlowRepo> startImport(WidgetTester tester) async {
      final db = FakeFirebaseFirestore();
      final repo = _SlowRepo(db);
      await _open(tester, _host(db, repo: repo, picked: _csv('carte.csv', csv)));
      await _pick(tester);
      await tester.tap(find.text('Importer vos vins'));
      await tester.pump();
      return repo;
    }

    testWidgets('l\'avancement « X sur N » est visible dans la zone du fichier', (tester) async {
      final repo = await startImport(tester);

      expect(find.text('Import en cours : 1 sur 2'), findsOneWidget);
      expect(find.text('2 vins prêts à importer'), findsNothing);

      repo.gate.complete();
      await tester.pumpAndSettle();
      await _flushToast(tester);
    });

    testWidgets('un second tap ne lance qu\'un appel à createMany', (tester) async {
      final repo = await startImport(tester);

      await tester.tap(find.byType(Button), warnIfMissed: false);
      await tester.pump();
      expect(repo.calls, 1);

      repo.gate.complete();
      await tester.pumpAndSettle();
      await _flushToast(tester);
    });

    testWidgets('un retour laisse l\'écran affiché', (tester) async {
      final repo = await startImport(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Importer votre carte'), findsOneWidget);
      expect(find.text('ouvrir'), findsNothing);

      repo.gate.complete();
      await tester.pumpAndSettle();
      await _flushToast(tester);
    });
  });

  testWidgets('sélection annulée : rien ne change', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore()));
    await _pick(tester);

    expect(find.text('Appuyez pour choisir un fichier'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });

  testWidgets('sans fiche : import inactif même avec un fichier valide', (tester) async {
    await _open(tester, _host(FakeFirebaseFirestore(), est: null, picked: _csv('carte.csv', '$_head\nMargaux;;60;Bordeaux;;')));
    await _pick(tester);

    expect(find.text('1 vin prêt à importer'), findsOneWidget);
    expect(_importEnabled(tester), isFalse);
  });
}
