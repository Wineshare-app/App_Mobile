import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/search_gateway.dart';
import 'package:wineshare/util/explore_search.dart';

import 'explore_fixtures.dart';

/// Passerelle factice dont chaque réponse est tenue par le test : on décide quand (et si) elle arrive.
class _FakeGateway implements SearchGateway {
  final calls = <String>[];
  final _places = <String, Completer<List<String>?>>{};
  final _wines = <String, Completer<List<String>?>>{};

  @override
  Future<List<String>?> establishmentIds(String query) {
    calls.add('lieux:$query');
    return (_places[query] = Completer()).future;
  }

  @override
  Future<List<String>?> wineIds(String query) {
    calls.add('vins:$query');
    return (_wines[query] = Completer()).future;
  }

  @override
  Future<List<String>?> userIds(String query) => throw UnimplementedError();

  /// Clics rapportés : (index, requête, identifiant), dans l'ordre.
  final clicks = <(String, String, String)>[];

  @override
  Future<void> clicked({required String index, required String query, required String objectId}) async =>
      clicks.add((index, query, objectId));

  void answer(String query, {List<String>? places, List<String>? wines}) {
    _places[query]!.complete(places);
    _wines[query]!.complete(wines);
  }
}

// Base : « Le Barav » (bar, partenaire), « La Cave d'Or » (caviste) ; vins : Margaux (aux deux),
// Saint-Émilion (à la Cave d'Or seulement). « zzz » ne correspond localement à rien.
void main() {
  late FakeFirebaseFirestore db;

  setUpAll(loadFrenchTranslations);

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedExplore(db);
  });

  const ms = Duration(milliseconds: 1);

  /// Comme dans l'app, le conteneur vit dans l'arbre de widgets : démonté en fin de test, il annule
  /// les délais d'attente encore en cours (sinon « Timer is still pending »).
  Future<({ProviderContainer c, _FakeGateway gw})> start(WidgetTester tester) async {
    final gw = _FakeGateway();
    await tester.pumpWidget(ProviderScope(
      overrides: [...exploreOverrides(db), searchGatewayProvider.overrideWithValue(gw)],
      child: Consumer(builder: (context, ref, _) {
        ref.watch(exploreResultsProvider);
        return const SizedBox();
      }),
    ));
    final c = ProviderScope.containerOf(tester.element(find.byType(Consumer)));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50)); // chargement des données
    }
    return (c: c, gw: gw);
  }

  /// Une frappe : le texte change, puis l'image suivante recalcule les fournisseurs (délai d'attente lancé).
  Future<void> type(WidgetTester tester, ProviderContainer c, String query, {bool partnersOnly = false}) async {
    c.read(exploreFiltersProvider.notifier).state = ExploreFilters(query: query, partnersOnly: partnersOnly);
    await tester.pump();
  }

  List<String> places(ProviderContainer c) => c.read(exploreResultsProvider).places.map((p) => p.e.id).toList();
  List<String> wines(ProviderContainer c) => c.read(exploreResultsProvider).wines.map((o) => o.wine.id).toList();

  testWidgets('une seule demande, 300 ms après la dernière frappe (annulée par une nouvelle frappe)', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'ma');
    await tester.pump(const Duration(milliseconds: 200));
    await type(tester, c, 'mar');
    await tester.pump(const Duration(milliseconds: 200));
    await type(tester, c, 'marg');
    await tester.pump(const Duration(milliseconds: 299));
    expect(gw.calls, isEmpty);

    await tester.pump(ms);
    expect(gw.calls, ['lieux:marg', 'vins:marg']);
  });

  testWidgets('moins de 2 caractères (espaces non comptés) : aucune demande, filtre local', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, ' a ');
    await tester.pump(const Duration(seconds: 1));

    expect(gw.calls, isEmpty);
    expect(places(c), ['le-barav', 'la-cave-d-or']); // « a » est dans les deux, comme avant
  });

  testWidgets('la requête envoyée est rognée', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, '  margaux ');
    await tester.pump(const Duration(milliseconds: 300));

    expect(gw.calls, ['lieux:margaux', 'vins:margaux']);
  });

  testWidgets('avec les identifiants : trouvés par identifiant même si le texte ne correspond pas', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'zzz');
    await tester.pump(const Duration(milliseconds: 300));
    gw.answer('zzz', places: ['la-cave-d-or'], wines: ['saint-emilion']);
    await tester.pump();

    expect(places(c), ['la-cave-d-or']);
    // Saint-Émilion par son identifiant ; Margaux parce qu'il est servi à La Cave d'Or (§ 3.4).
    expect(wines(c).toSet(), {'saint-emilion', 'margaux'});
  });

  testWidgets('faute de frappe : trouvé par la recherche, pas par le filtre local', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'margux');
    await tester.pump(const Duration(milliseconds: 300));
    expect(wines(c), isEmpty); // en attente : filtre local, qui ne trouve rien
    gw.answer('margux', places: [], wines: ['margaux']);
    await tester.pump();

    expect(wines(c), ['margaux']);
  });

  testWidgets('les filtres de la feuille restent appliqués après les identifiants', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'zzz', partnersOnly: true);
    await tester.pump(const Duration(milliseconds: 300));
    gw.answer('zzz', places: ['la-cave-d-or', 'le-barav'], wines: ['saint-emilion', 'margaux']);
    await tester.pump();

    expect(places(c), ['le-barav']); // La Cave d'Or n'est pas partenaire
    // Saint-Émilion n'est servi que par un non-partenaire : il disparaît ; Margaux est réduit au Barav.
    expect(wines(c), ['margaux']);
    expect(c.read(exploreResultsProvider).wines.single.places.map((p) => p.place.e.id), ['le-barav']);
  });

  testWidgets('pendant l’attente de la réponse : le résultat de l’ancien filtre, ni vide ni autre requête', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'margaux');
    expect(wines(c), ['margaux']); // avant même la fin du délai
    await tester.pump(const Duration(milliseconds: 300));
    expect(gw.calls, ['lieux:margaux', 'vins:margaux']);
    expect(wines(c), ['margaux']); // demande partie, réponse pas encore là
    gw.answer('margaux', places: [], wines: ['saint-emilion']);
    await tester.pump();
    expect(wines(c).toSet(), {'margaux', 'saint-emilion'}); // le filtre local garde Margaux, Algolia ajoute Saint-Émilion
    expect(places(c), isEmpty);

    // Nouvelle saisie : tant que sa réponse n'est pas là, ce n'est pas le résultat de « margaux ».
    await type(tester, c, 'cave');
    await tester.pump(const Duration(milliseconds: 100));
    expect(places(c), ['la-cave-d-or']); // filtre local de « cave » (les identifiants de « margaux » n'en donnaient aucun)
  });

  testWidgets('recherche indisponible (null) : le filtre local d’avant', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'margaux');
    await tester.pump(const Duration(milliseconds: 300));
    gw.answer('margaux', places: null, wines: null);
    await tester.pump();

    expect(wines(c), ['margaux']);
    expect(places(c), isEmpty); // aucune fiche ne contient « margaux » dans son texte
  });

  testWidgets('une seule des deux réponses indisponible : filtre local pour les deux onglets', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'zzz');
    await tester.pump(const Duration(milliseconds: 300));
    gw.answer('zzz', places: ['la-cave-d-or'], wines: null);
    await tester.pump();

    expect(places(c), isEmpty);
    expect(wines(c), isEmpty);
  });

  testWidgets('réponse tardive d’une ancienne requête : ne remplace pas la requête courante', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'marg');
    await tester.pump(const Duration(milliseconds: 300));
    await type(tester, c, 'saint');
    await tester.pump(const Duration(milliseconds: 300));
    expect(gw.calls, ['lieux:marg', 'vins:marg', 'lieux:saint', 'vins:saint']);

    gw.answer('saint', places: [], wines: ['saint-emilion']);
    await tester.pump();
    expect(wines(c), ['saint-emilion']);

    gw.answer('marg', places: [], wines: ['margaux']); // arrive en retard
    await tester.pump();
    expect(wines(c), ['saint-emilion']);
  });

  testWidgets('réponse tardive reçue pendant le délai de la saisie suivante : ignorée', (tester) async {
    final (:c, :gw) = await start(tester);

    await type(tester, c, 'marg');
    await tester.pump(const Duration(milliseconds: 300));
    await type(tester, c, 'saint-emilion');
    await tester.pump(const Duration(milliseconds: 100));

    gw.answer('marg', places: [], wines: ['margaux']);
    await tester.pump();

    expect(wines(c), ['saint-emilion']); // filtre local de la requête courante
  });
}
