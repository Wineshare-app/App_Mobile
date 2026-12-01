import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider, wineRepositoryProvider;
import 'package:wineshare_pro/provider/events_provider.dart' show mediaStorageProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/page/wine_list/wine_form_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _est = EstablishmentModel(id: 'le-barav', name: 'Le Barav');

/// `MediaStorage` sans Firebase : aucune photo n'est envoyée dans ces tests.
class _Storage extends MediaStorage {}

/// Le vin du catalogue factice, proposé en suggestion.
const _margaux = WineModel(id: 'margaux', name: 'Château Margaux 2018', region: 'Bordeaux, France', appellation: 'Margaux AOC', country: 'FR');

const _entry = WineEntry(id: 'e1', wineId: 'margaux', name: 'Château Margaux 2018', region: 'Bordeaux, France', appellation: 'Margaux AOC', country: 'FR', glassPrice: 12, rank: 0);

/// Routeur minimal (sans les guards de l'app) : un écran vide, le formulaire poussé dessus.
class _TestRouter extends RootStackRouter {
  @override
  final Map<String, PageFactory> pagesMap = {
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold()),
    WineFormRoute.name: (data) => MaterialPageX<dynamic>(routeData: data, child: WineFormPage(entry: data.argsAs<WineFormRouteArgs>().entry)),
  };

  @override
  List<RouteConfig> get routes => [RouteConfig('Home', path: '/'), RouteConfig(WineFormRoute.name, path: '/wine-form')];
}

/// [router] : le formulaire n'est pas monté d'office, le test le pousse (parcours qui naviguent).
Widget _host(FakeFirebaseFirestore db, {WineEntry? entry, _TestRouter? router}) => ProviderScope(
      overrides: [
        myEstablishmentProvider.overrideWith((_) => _est),
        wineListRepositoryProvider.overrideWithValue(WineListRepository(db)),
        wineRepositoryProvider.overrideWithValue(WineRepository(db)),
        wineCatalogProvider.overrideWith((_) => const [_margaux]),
        mediaStorageProvider.overrideWithValue(_Storage()),
      ],
      child: router == null
          ? MaterialApp(builder: EasyLoading.init(), home: WineFormPage(entry: entry))
          : MaterialApp.router(routerDelegate: router.delegate(), routeInformationParser: router.defaultRouteParser(), builder: EasyLoading.init()),
    );

/// Écran haut : tout le formulaire est monté, sans défilement.
Future<void> _pump(WidgetTester tester, Widget host) async {
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(host);
  await tester.pumpAndSettle();
}

/// Laisse partir le toast d'EasyLoading (minuterie de 2 s) avant la fin du test.
Future<void> _flushToast(WidgetTester tester) => tester.pump(const Duration(seconds: 3));

/// Textes des champs de saisie, dans l'ordre : intitulé, prix verre, prix bouteille, région, appellation.
List<String> _fieldValues(WidgetTester tester) => tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller!.text).toList();

/// Libellés des puces sélectionnées (la puce Pays du vin).
List<String> _selectedChips(WidgetTester tester) => tester.widgetList<WsChip>(find.byType(WsChip)).where((c) => c.selected).map((c) => c.label).toList();

bool _saveEnabled(WidgetTester tester) => tester.widget<Button>(find.widgetWithText(Button, 'Enregistrer le vin')).enabled;

CollectionReference<Map<String, dynamic>> _list(FakeFirebaseFirestore db) =>
    db.collection(FsCollections.establishments).doc('le-barav').collection('wineList');

void main() {
  setUpAll(_loadFr);

  testWidgets('ajout : bouton actif après intitulé, prix et région saisie', (tester) async {
    await _pump(tester, _host(FakeFirebaseFirestore()));

    expect(find.text('Ajouter un vin'), findsOneWidget);
    expect(find.text('Suggestions issues des vins déjà référencés'), findsOneWidget);
    expect(find.text('Supprimer ce vin'), findsNothing);
    expect(_saveEnabled(tester), isFalse);

    await tester.enterText(find.widgetWithText(TextField, 'Château Margaux 2018'), 'Chianti Classico');
    await tester.enterText(find.widgetWithText(TextField, '60'), '30');
    await tester.pump();
    expect(_saveEnabled(tester), isFalse); // l'origine manque

    // Deux champs directement dans le formulaire : la région obligatoire, l'appellation facultative.
    expect(find.textContaining('Région', findRichText: true), findsOneWidget);
    expect(find.textContaining('Appellation', findRichText: true), findsOneWidget);
    expect(find.text('Valider'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'Bordeaux'), 'Toscane');
    await tester.tap(find.text('🇮🇹 Italie'));
    await tester.pump();

    expect(_fieldValues(tester).sublist(3), ['Toscane', '']);
    expect(_saveEnabled(tester), isTrue);

    await tester.enterText(find.widgetWithText(TextField, 'Margaux AOC'), 'Chianti DOCG');
    await tester.enterText(find.widgetWithText(TextField, 'Toscane'), '');
    await tester.pump();
    expect(_saveEnabled(tester), isFalse); // l'appellation seule ne suffit pas
  });

  testWidgets('prix : aucun astérisque, ligne d\'aide visible, un seul prix (verre) suffit', (tester) async {
    await _pump(tester, _host(FakeFirebaseFirestore()));

    for (final label in ['Prix au verre', 'Prix bouteille']) {
      final field = tester.widget<WsFieldLabel>(find.byWidgetPredicate((w) => w is WsFieldLabel && w.text == label));
      expect(field.required, isFalse, reason: label);
    }
    expect(find.text('Un seul des deux prix suffit.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Château Margaux 2018'), 'Chianti Classico');
    await tester.enterText(find.widgetWithText(TextField, '12'), '9');
    await tester.enterText(find.widgetWithText(TextField, 'Bordeaux'), 'Toscane');
    await tester.pump();
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets('prix vidés après saisie : « Indiquez au moins un prix. »', (tester) async {
    await _pump(tester, _host(FakeFirebaseFirestore()));

    await tester.enterText(find.widgetWithText(TextField, '12'), '9');
    await tester.pump();
    expect(find.text('Indiquez au moins un prix.'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, '9'), '');
    await tester.pump();
    expect(find.text('Indiquez au moins un prix.'), findsOneWidget);
  });

  testWidgets('suggestion : « Châ » propose le vin du catalogue, le choisir remplit les deux champs', (tester) async {
    await _pump(tester, _host(FakeFirebaseFirestore()));

    await tester.enterText(find.widgetWithText(TextField, 'Château Margaux 2018'), 'Châ');
    await tester.pump();
    final suggestion = find.widgetWithText(ListTile, 'Château Margaux 2018');
    expect(suggestion, findsOneWidget);

    await tester.tap(suggestion);
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Château Margaux 2018'), findsNothing);
    expect(_fieldValues(tester).sublist(3), ['Bordeaux', 'Margaux AOC']);
    // Le pays du vin suggéré (France) est sélectionné.
    expect(_selectedChips(tester).single, endsWith('France'));
  });

  testWidgets('ajout enregistré : l\'entrée est en base, liée au vin choisi, et le formulaire se ferme', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.wines).doc('margaux').set({'name': 'Château Margaux 2018', 'establishmentIds': <String>[]});
    final router = _TestRouter();
    await _pump(tester, _host(db, router: router));
    router.push(WineFormRoute());
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Château Margaux 2018'), 'Châ');
    await tester.pump();
    await tester.tap(find.widgetWithText(ListTile, 'Château Margaux 2018'));
    await tester.enterText(find.widgetWithText(TextField, '12'), '14');
    await tester.pump();
    await tester.tap(find.widgetWithText(Button, 'Enregistrer le vin'));
    await tester.pumpAndSettle();

    final entry = (await _list(db).get()).docs.single.data();
    expect(entry['wineId'], 'margaux');
    expect(entry['region'], 'Bordeaux, France');
    expect(entry['glassPrice'], 14);
    expect(find.byType(WineFormPage), findsNothing);
    expect(find.text('Vin ajouté'), findsOneWidget);
    await _flushToast(tester);
  });

  testWidgets('modification : préremplie, « Supprimer ce vin » confirme puis retire l\'entrée', (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection(FsCollections.wines).doc('margaux').set({'name': 'Château Margaux 2018', 'establishmentIds': ['le-barav']});
    await _list(db).doc('e1').set({'name': 'Château Margaux 2018', 'wineId': 'margaux', 'glassPrice': 12, 'rank': 0});
    final router = _TestRouter();
    await _pump(tester, _host(db, router: router));
    router.push(WineFormRoute(entry: _entry));
    await tester.pumpAndSettle();

    expect(find.text('Modifier le vin'), findsOneWidget);
    // Valeur et indice identiques : on lit les contrôleurs plutôt que le texte affiché.
    expect(_fieldValues(tester), ['Château Margaux 2018', '12', '', 'Bordeaux', 'Margaux AOC']);
    expect(_selectedChips(tester).single, endsWith('France'));
    expect(_saveEnabled(tester), isTrue);

    await tester.tap(find.text('Supprimer ce vin'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer ce vin ?'), findsOneWidget);
    expect(find.text('Il disparaîtra de votre carte et de votre fiche.'), findsOneWidget);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect((await _list(db).get()).docs, isEmpty);
    expect((await db.collection(FsCollections.wines).doc('margaux').get()).data()!['establishmentIds'], isEmpty);
    expect(find.byType(WineFormPage), findsNothing);
    expect(find.text('Vin supprimé'), findsOneWidget);
    await _flushToast(tester);
  });

  testWidgets('modification : formulaire modifié, le retour demande confirmation', (tester) async {
    await _pump(tester, _host(FakeFirebaseFirestore(), entry: _entry));

    await tester.enterText(find.widgetWithText(TextField, '12'), '13');
    await tester.pump();
    await tester.tap(find.byType(ButtonBack));
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
  });
}
