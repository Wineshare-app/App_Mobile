import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/util/explore_search.dart';

import 'explore_fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;

  // Libellés de type réels (« Caviste », « Bar à vin ») : ils font partie du texte cherché.
  setUpAll(loadFrenchTranslations);

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seedExplore(db);
  });

  Future<ProviderContainer> container() async {
    final c = ProviderContainer(overrides: exploreOverrides(db));
    addTearDown(c.dispose);
    c.listen(exploreDataProvider, (_, _) {});
    c.listen(explorePositionProvider, (_, _) {});
    await c.read(exploreDataProvider.future);
    await c.read(explorePositionProvider.future);
    c.listen(exploreResultsProvider, (_, _) {});
    c.listen(exploreDiscoveryProvider, (_, _) {});
    c.listen(activePromotionsProvider, (_, _) {});
    return c;
  }

  test('seuls les établissements visibles, carte des vins lue par groupe de collections', () async {
    final c = await container();
    final data = c.read(exploreDataProvider).requireValue;
    expect(data.establishments.map((e) => e.id).toSet(), {'le-barav', 'la-cave-d-or'});
    expect(data.entries.map((e) => '${e.establishmentId}/${e.wineId}').toSet(),
        {'le-barav/margaux', 'la-cave-d-or/margaux', 'la-cave-d-or/saint-emilion', 'prive/margaux'});

    final wines = c.read(exploreResultsProvider).wines;
    final margaux = wines.firstWhere((o) => o.wine.id == 'margaux');
    expect(margaux.searchCount, 3);
    // La fiche privée n'apparaît pas dans « Disponible chez » ; sans position, le partenaire d'abord.
    expect(margaux.places.map((p) => p.place.e.id), ['le-barav', 'la-cave-d-or']);
    expect(margaux.shown.bottlePrice, 12);
    expect(wines.firstWhere((o) => o.wine.id == 'saint-emilion').searchCount, 0);
  });

  test('les vins les plus recherchés : 20 au plus', () async {
    await seedManyWines(db, 25);
    final c = await container();
    expect(c.read(exploreDiscoveryProvider).topWines, hasLength(20));
  });

  test('plafond de 5 vins par carte hors Premium, comme la fiche ; toute la carte pour un Premium', () async {
    final est = db.collection(FsCollections.establishments);
    await est.doc('le-barav').update({'premium': true});
    // 9 vins de plus sur chaque fiche, rang inversé : le premier du pro est x8 (rang 2), le dernier x0 (rang 10).
    for (final id in ['le-barav', 'la-cave-d-or']) {
      for (var i = 0; i < 9; i++) {
        await est.doc(id).collection('wineList').doc('x$i').set({'name': 'Vin $i', 'wineId': 'x$i', 'rank': 10 - i});
      }
    }
    final c = await container();
    final entries = c.read(exploreDataProvider).requireValue.entries;
    Set<String> of(String id) => entries.where((e) => e.establishmentId == id).map((e) => e.wineId).toSet();

    // Non Premium : margaux (0), saint-emilion (1), puis x8, x7, x6 (rangs 2 à 4) ; x5 à x0 sont hors plafond.
    expect(of('la-cave-d-or'), {'margaux', 'saint-emilion', 'x8', 'x7', 'x6'});
    // Premium : margaux + les 9 vins.
    expect(of('le-barav').length, 10);

    // La recherche suit : un vin hors plafond n'est « disponible » que chez l'établissement Premium.
    final wines = c.read(exploreResultsProvider).wines;
    expect(wines.firstWhere((o) => o.wine.id == 'x0').places.map((p) => p.place.e.id), ['le-barav']);
    expect(wines.firstWhere((o) => o.wine.id == 'x8').places.map((p) => p.place.e.id).toSet(), {'le-barav', 'la-cave-d-or'});
  });

  test('promotions actives d’établissements visibles, nom et ville joints', () async {
    final c = await container();
    final list = c.read(activePromotionsProvider);
    expect(list.map((p) => p.$1.promo.id), ['active']);
    expect(list.single.$2.name, 'Le Barav');
    expect(list.single.$2.city, 'Paris 3e');
    expect(c.read(exploreDiscoveryProvider).banner, isNotNull);
  });

  test('découverte : incontournables et vins les plus recherchés', () async {
    final c = await container();
    final d = c.read(exploreDiscoveryProvider);
    expect(d.mustSee.map((p) => p.e.id), ['le-barav', 'la-cave-d-or']);
    expect(d.thumbs['le-barav'], ['https://example.test/m.jpg']);
    expect(d.topWines.map((o) => o.wine.id), ['margaux', 'saint-emilion']);
  });

  test('recherche et filtres', () async {
    final c = await container();
    c.read(exploreFiltersProvider.notifier).state = const ExploreFilters(query: 'margaux');
    expect(c.read(exploreResultsProvider).wines.map((o) => o.wine.id), ['margaux']);

    c.read(exploreFiltersProvider.notifier).state = const ExploreFilters(partnersOnly: true);
    final r = c.read(exploreResultsProvider);
    expect(r.places.map((p) => p.e.id), ['le-barav']);
    // Saint-Émilion n'est servi que par un non-partenaire : il disparaît.
    expect(r.wines.map((o) => o.wine.id), ['margaux']);
    expect(r.wines.single.places.map((p) => p.place.e.id), ['le-barav']);
  });

  test('un vin est cherché sur TOUS ses lieux, puis réduit à ceux qui passent les filtres (§ 3.4)', () async {
    final c = await container();
    // « barav » ne trouve Margaux que par le Barav, qui n'est pas caviste : Margaux reste, chez La Cave d'Or seule.
    c.read(exploreFiltersProvider.notifier).state = const ExploreFilters(query: 'barav', type: 'caviste');
    final wines = c.read(exploreResultsProvider).wines;
    expect(wines.map((o) => o.wine.id), ['margaux']);
    expect(wines.single.places.map((p) => p.place.e.id), ['la-cave-d-or']);
  });

  test('en mode Carte, « caviste » ou « bar à vin » (l’indice de la carte) donnent des épingles', () async {
    final c = await container();
    c.read(exploreFiltersProvider.notifier).state = const ExploreFilters(query: 'caviste');
    expect(mapPlaces(c.read(exploreResultsProvider).places).map((p) => p.e.id), ['la-cave-d-or']);
    c.read(exploreFiltersProvider.notifier).state = const ExploreFilters(query: 'bar à vin');
    expect(mapPlaces(c.read(exploreResultsProvider).places).map((p) => p.e.id), ['le-barav']);
  });

  test('vignettes : les 2 premières entrées par rang, puis seulement celles qui ont une photo', () async {
    // La Cave d'Or : rangs 0 et 1 sans photo, rang 2 avec photo → aucune vignette.
    await db.collection(FsCollections.establishments).doc('la-cave-d-or').collection('wineList').doc('chablis')
        .set({'wineId': 'chablis', 'name': 'Chablis', 'bottlePrice': 20, 'rank': 2, 'image': 'https://example.test/c.jpg'});
    final c = await container();
    final thumbs = c.read(exploreDiscoveryProvider).thumbs;
    expect(thumbs['le-barav'], ['https://example.test/m.jpg']);
    expect(thumbs['la-cave-d-or'], isNull);
  });

  test('ExploreReader.establishments : requête visible == true (compatible avec la règle prévue au § 2.6)', () async {
    final list = await ExploreReader(db).establishments();
    expect(list.map((e) => e.id).toSet(), {'le-barav', 'la-cave-d-or'});
  });

  group('WineSearchCounter', () {
    Future<int?> count(String id) async => ((await db.collection(FsCollections.wines).doc(id).get()).data()?['searchCount'] as num?)?.toInt();

    test('+1 une seule fois par vin et par session', () async {
      final counter = WineSearchCounter(write: ExploreReader(db).incrementSearch, uid: () => 'u1');
      counter.record('margaux');
      counter.record('margaux');
      counter.record('saint-emilion');
      await pumpEventQueue();
      expect(await count('margaux'), 4);
      expect(await count('saint-emilion'), 1);
    });

    test('rien pour un invité', () async {
      final counter = WineSearchCounter(write: ExploreReader(db).incrementSearch, uid: () => null);
      counter.record('margaux');
      await pumpEventQueue();
      expect(await count('margaux'), 3);
    });

    test('vin absent du catalogue ou entrée hors catalogue : erreur avalée, rien écrit', () async {
      final written = <String>[];
      final counter = WineSearchCounter(write: (id) async {
        written.add(id);
        await ExploreReader(db).incrementSearch(id);
      }, uid: () => 'u1');
      counter.record('inconnu');
      counter.record('entry:le-barav/x');
      await pumpEventQueue();
      expect(written, ['inconnu']);
      expect((await db.collection(FsCollections.wines).doc('inconnu').get()).exists, isFalse);
    });
  });
}
