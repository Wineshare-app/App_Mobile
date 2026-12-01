import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/search_gateway.dart';
import 'package:wineshare/view/page/explore/explore_page.dart';
import 'package:wineshare/view/widget/explore_cards.dart';
import 'package:wineshare/view/widget/filter_controls.dart';

import 'explore_fixtures.dart';

UserProvider _guest() => UserProvider(fromJson: (json, type) => json);

/// Repli de recherche (filtre local) qui note les clics rapportés : (index, texte cherché, identifiant).
class _ClickGateway extends NoSearchGateway {
  final List<(String, String, String)> clicks;
  _ClickGateway(this.clicks);

  @override
  Future<void> clicked({required String index, required String query, required String objectId}) async =>
      clicks.add((index, query, objectId));
}

Widget _host(FakeFirebaseFirestore db, List<String> counted, [SearchGateway? gateway]) => ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => _guest()),
        ...exploreOverrides(db),
        if (gateway != null) searchGatewayProvider.overrideWithValue(gateway),
        wineSearchCounterProvider.overrideWithValue(WineSearchCounter(write: (id) async => counted.add(id), uid: () => 'u1')),
      ],
      child: const MaterialApp(home: Scaffold(body: ExplorePage())),
    );

/// Textes rendus avec les vraies traductions françaises, à une largeur de téléphone.
void main() {
  late FakeFirebaseFirestore db;
  late List<String> counted;

  setUpAll(loadFrenchTranslations);

  setUp(() async {
    db = FakeFirebaseFirestore();
    counted = [];
    await seedExplore(db);
    await seedTasting(db);
  });

  Future<void> pump(WidgetTester tester, [SearchGateway? gateway, double height = 2600]) async {
    tester.view.physicalSize = Size(390, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_host(db, counted, gateway));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  testWidgets('découverte : bannière, dégustations, adresses et vins les plus recherchés', (tester) async {
    await pump(tester);
    expect(find.byType(ExplorePromoBanner), findsOneWidget);
    expect(find.text('Nos promotions du moment'), findsOneWidget);
    expect(find.text('Dernières dégustations'), findsOneWidget);
    expect(find.byType(ExploreTastingCard), findsOneWidget);
    expect(find.text('Adresses incontournables'), findsOneWidget);
    expect(find.byType(ExplorePlaceCard), findsNWidgets(2));
    expect(find.text('Vins les plus recherchés'), findsOneWidget);
    expect(find.byType(WsWineRow), findsNWidgets(2));
  });

  testWidgets('découverte sur une base vide : un état vide, pas une page blanche', (tester) async {
    db = FakeFirebaseFirestore();
    await pump(tester);
    expect(find.text('Rien à découvrir pour le moment'), findsOneWidget);
    expect(find.text('Aucun résultat…'), findsNothing);
  });

  testWidgets('toute la page sur le fond crème du fil et de la fiche (feedBackground)', (tester) async {
    await pump(tester);
    final page = find.byType(ExplorePage);
    final background = tester.widget<ColoredBox>(find.descendant(of: page, matching: find.byType(ColoredBox)).first);
    expect(background.color, WsColor.feedBackground);
    // Le fond couvre tout l'onglet, barre d'état comprise.
    expect(tester.getSize(find.descendant(of: page, matching: find.byType(ColoredBox)).first), tester.getSize(page));
  });

  testWidgets('toucher un vin de « Vins les plus recherchés » ne compte pas de recherche (§ 2.4)', (tester) async {
    await pump(tester);
    await tester.tap(find.byType(WsWineRow).first);
    await tester.pumpAndSettle();
    expect(counted, isEmpty);
    expect(find.text('Où le trouver ?'), findsOneWidget);
  });

  testWidgets('recherche : onglet Vins avec « Disponible chez », puis Établissements', (tester) async {
    await pump(tester);
    await type(tester, 'margaux');
    expect(find.text('Adresses incontournables'), findsNothing);
    expect(find.text('1 résultat'), findsOneWidget);
    expect(find.byType(ExploreWineCard), findsOneWidget);
    expect(find.text('Château Margaux Millésime 2018'), findsOneWidget);
    expect(find.text('Disponible chez Le Barav & 1 autre établissement'), findsOneWidget);
    expect(find.text('12 €'), findsOneWidget);
    expect(find.text('/ bouteille'), findsOneWidget);

    await type(tester, 'paris');
    await tester.tap(find.text('Établissements'));
    await tester.pump();
    expect(find.byType(ExploreEstablishmentCard), findsNWidgets(2));
    expect(find.text('2 résultats'), findsOneWidget);
    expect(find.text('Paris 3e'), findsOneWidget);
    expect(find.text('Partenaire'), findsOneWidget);
  });

  Future<void> more(WidgetTester tester) async {
    await tester.tap(find.text('Afficher plus'));
    await tester.pump();
  }

  testWidgets('résultats : 5 vins puis 10 après « Afficher plus », compteur = total, bouton absent une fois tout affiché', (tester) async {
    await seedManyWines(db, 8);
    await pump(tester, null, 8000);
    await type(tester, 'cuvée');
    expect(find.byType(ExploreWineCard), findsNWidgets(5));
    expect(find.text('8 résultats'), findsOneWidget);
    await more(tester);
    expect(find.byType(ExploreWineCard), findsNWidgets(8));
    expect(find.text('8 résultats'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('résultats : chaque appui ajoute 5 vins', (tester) async {
    await seedManyWines(db, 12);
    await pump(tester, null, 8000);
    await type(tester, 'cuvée');
    await more(tester);
    expect(find.byType(ExploreWineCard), findsNWidgets(10));
    expect(find.text('Afficher plus'), findsOneWidget);
  });

  testWidgets('résultats : pas de bouton à 5 vins ou moins', (tester) async {
    await seedManyWines(db, 5);
    await pump(tester, null, 8000);
    await type(tester, 'cuvée');
    expect(find.byType(ExploreWineCard), findsNWidgets(5));
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('résultats : retour à 5 vins quand la recherche change', (tester) async {
    await seedManyWines(db, 12);
    await pump(tester, null, 8000);
    await type(tester, 'cuvée');
    await more(tester);
    expect(find.byType(ExploreWineCard), findsNWidgets(10));
    await type(tester, 'cuvée 0');
    expect(find.byType(ExploreWineCard), findsNWidgets(5));
  });

  testWidgets('résultats : retour à 5 vins quand l\'onglet change', (tester) async {
    await seedManyWines(db, 12);
    await pump(tester, null, 8000);
    await type(tester, 'cuvée');
    await more(tester);
    await tester.tap(find.text('Établissements'));
    await tester.pump();
    await tester.tap(find.text('Vins'));
    await tester.pump();
    expect(find.byType(ExploreWineCard), findsNWidgets(5));
  });

  testWidgets('découverte : 5 vins les plus recherchés, puis 10 après « Afficher plus »', (tester) async {
    await seedManyWines(db, 12);
    await pump(tester, null, 8000);
    expect(find.byType(WsWineRow), findsNWidgets(5));
    await more(tester);
    expect(find.byType(WsWineRow), findsNWidgets(10));
    await more(tester);
    expect(find.byType(WsWineRow), findsNWidgets(14));
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('toucher un vin des résultats compte une recherche et liste ses lieux, le partenaire d’abord', (tester) async {
    await pump(tester);
    await type(tester, 'margaux');
    await tester.tap(find.byType(ExploreWineCard));
    await tester.pumpAndSettle();
    expect(counted, ['margaux']);
    expect(find.text('Où le trouver ?'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Le Barav')).dy, lessThan(tester.getTopLeft(find.text("La Cave d'Or")).dy));
    expect(find.text('12 € / bouteille'), findsOneWidget);
  });

  testWidgets('toucher un vin des résultats rapporte le clic à la recherche (index des vins, texte cherché, identifiant)', (tester) async {
    final clicks = <(String, String, String)>[];
    await pump(tester, _ClickGateway(clicks));
    await type(tester, 'margaux');
    await tester.tap(find.byType(ExploreWineCard));
    await tester.pumpAndSettle();
    expect(clicks, [(kWinesIndex, 'margaux', 'margaux')]);
  });

  testWidgets('toucher un vin de la découverte (sans texte cherché) ne rapporte aucun clic de recherche', (tester) async {
    final clicks = <(String, String, String)>[];
    await pump(tester, _ClickGateway(clicks));
    await tester.tap(find.byType(WsWineRow).first);
    await tester.pumpAndSettle();
    expect(clicks, isEmpty);
  });

  testWidgets('aucun résultat (p-078), puis la croix ramène à la découverte', (tester) async {
    await pump(tester);
    await type(tester, 'romanée-conti');
    expect(find.text('0 résultat'), findsOneWidget);
    expect(find.text('Aucun résultat…'), findsOneWidget);
    expect(find.text('Aucun résultat n\'a été trouvé pour votre recherche. Veuillez essayer autre chose ou une autre orthographe.'), findsOneWidget);

    await tester.tap(find.byIcon(WsGlyphs.close));
    await tester.pump();
    expect(find.text('Adresses incontournables'), findsOneWidget);
  });

  testWidgets('feuille Filtrer : « Établissements partenaires » puis « Appliquer »', (tester) async {
    await pump(tester);
    await tester.tap(find.byIcon(WsGlyphs.setting4));
    await tester.pumpAndSettle();
    expect(find.text('Filtrer'), findsOneWidget);
    expect(find.text('Toutes'), findsOneWidget);

    await tester.tap(find.descendant(of: find.widgetWithText(FilterSwitchRow, 'Établissements partenaires'), matching: find.byType(Switch)));
    await tester.pump();
    await tester.tap(find.text('Appliquer'));
    await tester.pumpAndSettle();

    // Filtre appliqué sans requête : on passe en résultats. Saint-Émilion (non-partenaire) disparaît.
    expect(find.byType(ExploreWineCard), findsOneWidget);
    await tester.tap(find.text('Établissements'));
    await tester.pump();
    expect(find.byType(ExploreEstablishmentCard), findsOneWidget);
    expect(find.text('Le Barav'), findsOneWidget);
  });
}
