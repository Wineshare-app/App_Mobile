import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/util/wine_price.dart';

EstablishmentModel _est(
  String id, {
  String name = '',
  String type = 'bar',
  String city = 'Paris 3e',
  String postalCode = '',
  String region = '',
  String department = '',
  String country = '',
  bool partner = false,
  bool premium = false,
  double rating = 0,
  int reviewsCount = 0,
  List<String> tags = const [],
  Map<String, dynamic> openingHours = const {},
}) =>
    EstablishmentModel(
      id: id,
      name: name.isEmpty ? id : name,
      type: type,
      city: city,
      postalCode: postalCode,
      region: region,
      department: department,
      country: country,
      partner: partner,
      premium: premium,
      rating: rating,
      reviewsCount: reviewsCount,
      tags: tags,
      openingHours: openingHours,
      visible: true,
    );

WineListEntry _entry(String est, String wineId, {double? glass, double? bottle, int rank = 0, String name = ''}) =>
    WineListEntry.fromMap(est, '$est-$wineId', {
      'wineId': wineId,
      'name': name.isEmpty ? wineId : name,
      if (glass != null) 'glassPrice': glass,
      if (bottle != null) 'bottlePrice': bottle,
      'rank': rank,
    });

void main() {
  group('matchesQuery', () {
    test('requête vide : tout passe', () {
      expect(matchesQuery('', 'Le Barav'), isTrue);
      expect(matchesQuery('  ,  ', 'Le Barav'), isTrue);
    });
    test('mots dans n’importe quel ordre, sans casse ni accents', () {
      expect(matchesQuery('paris bar', 'Le Barav Bar à vin Paris 3e'), isTrue);
      expect(matchesQuery('SAINT emilion', 'Saint-Émilion Grand Cru'), isTrue);
      expect(matchesQuery('bar lyon', 'Le Barav Paris 3e'), isFalse);
    });
    test('apostrophe typographique, trait d’union et ligatures équivalents', () {
      expect(matchesQuery('cave d’or', "La Cave d'Or"), isTrue);
      expect(matchesQuery("cave d'or", 'La Cave d’Or'), isTrue);
      expect(matchesQuery('saint-emilion', 'Saint Émilion Grand Cru'), isTrue);
      expect(matchesQuery('saint emilion', 'Saint–Émilion'), isTrue);
      expect(matchesQuery('coeur', 'Cœur de Loire'), isTrue);
      expect(matchesQuery('cœur', 'COEUR de Loire'), isTrue);
    });
    test('la virgule sépare des alternatives', () {
      expect(matchesQuery('Château Margaux, Sancerre', 'Sancerre blanc'), isTrue);
      expect(matchesQuery('Château Margaux, Sancerre', 'Château Margaux 2018'), isTrue);
      expect(matchesQuery('Château Margaux, Sancerre', 'Chablis'), isFalse);
    });
  });

  group('placeMatches / offerMatches (identifiants de la recherche externe)', () {
    final barav = PlaceHit(_est('barav', name: 'Le Barav', city: 'Paris 3e'));
    final cave = PlaceHit(_est('cave', name: "La Cave d'Or", type: 'caviste', city: 'Lyon'));
    final margaux = WineModel(id: 'margaux', name: 'Château Margaux 2018', region: 'Bordeaux, France');
    final offer = WineOffer(wine: margaux, places: [WinePlace(place: barav)]);
    final lone = WineOffer(wine: const WineModel(id: 'entry:barav/e1', name: 'Vin du pro'), places: [WinePlace(place: barav)]);
    ExploreMatch match({Set<String> places = const {}, Set<String> wines = const {}}) =>
        ExploreMatch(query: 'x', establishmentIds: places, wineIds: wines);

    test('le code postal et la région sont cherchés (CDC : recherche par région et code postal), sans clé Algolia', () {
      final lyon = PlaceHit(_est('lyon', name: 'Le Comptoir', city: 'Lyon 2e', postalCode: '69002', region: 'Auvergne-Rhône-Alpes'));
      expect(placeMatches('69002', lyon, 'Bar à vin'), isTrue);
      expect(placeMatches('auvergne', lyon, 'Bar à vin'), isTrue);
      expect(placeMatches('Auvergne-Rhône-Alpes', lyon, 'Bar à vin'), isTrue);
      expect(placeMatches('rhone alpes', lyon, 'Bar à vin'), isTrue, reason: 'accents et traits d\'union ignorés');
      expect(placeMatches('75003', lyon, 'Bar à vin'), isFalse);
      expect(placeMatches('bretagne', lyon, 'Bar à vin'), isFalse);
    });

    test('le département et le pays sont cherchés (CDC : recherche par département et par pays), sans clé Algolia', () {
      // « Gironde » ne figure ni dans la ville ni dans la région : seul le champ `department` peut la trouver.
      final bdx = PlaceHit(_est('bdx', name: 'Chez Margaux', city: 'Bordeaux', postalCode: '33000', region: 'Nouvelle-Aquitaine', department: 'Gironde', country: 'France'));
      expect(placeMatches('gironde', bdx, 'Bar à vin'), isTrue);
      expect(placeMatches('GIRONDE', bdx, 'Bar à vin'), isTrue, reason: 'casse ignorée');
      expect(placeMatches('france', bdx, 'Bar à vin'), isTrue);
      expect(placeMatches('gironde france', bdx, 'Bar à vin'), isTrue, reason: 'département ET pays');
      expect(placeMatches('33', bdx, 'Bar à vin'), isTrue, reason: 'le code du département se trouve dans le code postal');
      expect(placeMatches('landes, gironde', bdx, 'Bar à vin'), isTrue, reason: 'alternatives à virgule');
      expect(placeMatches('landes', bdx, 'Bar à vin'), isFalse);
      expect(placeMatches('belgique', bdx, 'Bar à vin'), isFalse);
    });

    test('une fiche sans département ni pays (fiches d\'avant) n\'est trouvée par aucun des deux, mais se cherche comme avant', () {
      final old = PlaceHit(_est('old', name: 'Vieille fiche', city: 'Bordeaux', postalCode: '33000', region: 'Nouvelle-Aquitaine'));
      expect(placeMatches('gironde', old, 'Bar à vin'), isFalse);
      expect(placeMatches('france', old, 'Bar à vin'), isFalse);
      expect(placeMatches('bordeaux', old, 'Bar à vin'), isTrue);
      expect(placeMatches('nouvelle aquitaine', old, 'Bar à vin'), isTrue);
      expect(placeMatches('33000', old, 'Bar à vin'), isTrue);
    });

    test('les tags ne se cherchent que pour un établissement Premium (invisibles sinon)', () {
      final premium = PlaceHit(_est('p', name: 'Le Comptoir', premium: true, tags: ['Terrasse']));
      final free = PlaceHit(_est('f', name: 'La Cave', tags: ['Terrasse']));
      expect(placeMatches('terrasse', premium, 'Bar à vin'), isTrue);
      expect(placeMatches('terrasse', free, 'Bar à vin'), isFalse);
      expect(placeMatches('cave', free, 'Bar à vin'), isTrue, reason: 'le reste du texte se cherche toujours');
    });

    test('une fiche sans code postal ni région (seed) se cherche comme avant', () {
      expect(placeMatches('barav', barav, 'Bar à vin'), isTrue);
      expect(placeMatches('75003', barav, 'Bar à vin'), isFalse);
    });

    test('sans identifiants : le filtre local d’avant, inchangé', () {
      expect(placeMatches('barav', barav, 'Bar à vin'), isTrue);
      expect(placeMatches('lyon', barav, 'Bar à vin'), isFalse);
      expect(offerMatches('margaux', offer), isTrue);
      expect(offerMatches('barav', offer), isTrue); // trouvé par le nom de son lieu
      expect(offerMatches('chablis', offer), isFalse);
    });

    test('établissement : les identifiants s’ajoutent au texte, sans rien retirer', () {
      final m = match(places: {'cave'});
      // « barav » est dans le texte de barav : trouvé même si Algolia ne l'a pas renvoyé (index neuf,
      // en retard, plafond de résultats, alternatives à virgule que seul le filtre local comprend).
      expect(placeMatches('barav', barav, 'Bar à vin', match: m), isTrue);
      // Une faute de frappe, que le texte ne trouverait pas, mais qu'Algolia a renvoyée.
      expect(placeMatches('cvae', cave, 'Caviste', match: m), isTrue);
      // Ni le texte ni Algolia : écarté.
      expect(placeMatches('cvae', barav, 'Bar à vin', match: m), isFalse);
    });

    test('vin du catalogue : trouvé par son texte ou par son identifiant', () {
      expect(offerMatches('margux', offer, match: match(wines: {'margaux'})), isTrue);
      expect(offerMatches('margaux', offer, match: match(wines: {'autre'})), isTrue);
      expect(offerMatches('margux', offer, match: match(wines: {'autre'})), isFalse);
    });

    test('vin : aussi trouvé par un de ses lieux, même avec une faute (« Le Barav » dans l’onglet Vins, § 3.4)', () {
      expect(offerMatches('barva', offer, match: match(places: {'barav'})), isTrue);
      expect(offerMatches('cvae', offer, match: match(places: {'cave'})), isFalse); // « cave » n'est pas un de ses lieux
    });

    test('vin hors catalogue (absent de l’index) : le filtre local suffit, Algolia ne le retire pas', () {
      final m = match(wines: {'autre'});
      expect(offerMatches('pro', lone, match: m), isTrue);
      expect(offerMatches('chablis', lone, match: m), isFalse);
    });

    test('une requête à cheval entre un vin et son lieu (« margaux barav ») reste trouvée', () {
      expect(offerMatches('margaux barav', offer, match: match()), isTrue);
    });
  });

  group('pastilles de la carte établissement', () {
    test('le type, puis le 1er tag', () {
      expect(cardChips('Caviste', ['Dégustation', 'Vins au verre']), ['Caviste', 'Dégustation']);
      expect(cardChips('Bar à vin', ['Tranquille', 'Petite restauration']), ['Bar à vin', 'Tranquille']);
      expect(cardChips('Caviste', []), ['Caviste']);
    });
    test('type absent ou inconnu : les 2 premiers tags', () {
      expect(cardChips('', ['Tranquille', 'Terrasse', 'Vins bio']), ['Tranquille', 'Terrasse']);
      expect(cardChips('', []), isEmpty);
    });
    test('un tag identique au type (casse et accents ignorés) est sauté', () {
      expect(cardChips('Caviste', ['Caviste', 'Dégustation']), ['Caviste', 'Dégustation']);
      expect(cardChips('Bar à vin', ['bar a vin', 'Terrasse']), ['Bar à vin', 'Terrasse']);
      expect(cardChips('Caviste', ['CAVISTE']), ['Caviste']);
    });
  });

  test('« Réinitialiser » vide la feuille mais garde la requête', () {
    final f = const ExploreFilters(query: 'margaux', partnersOnly: true, type: 'bar', maxDistanceKm: 5).cleared();
    expect(f.query, 'margaux');
    expect(f.hasSheetFilters, isFalse);
  });

  group('placePasses', () {
    final now = DateTime(2026, 9, 21, 19); // lundi 19:00
    final barav = PlaceHit(_est('barav', partner: true, openingHours: {'mon': {'closed': false, 'open': 1080, 'close': 1560}}), 800);
    final cave = PlaceHit(_est('cave', type: 'caviste'), 2500);
    final far = PlaceHit(_est('far'));

    bool passes(PlaceHit p, ExploreFilters f, {Set<String>? hosts}) => placePasses(p, f, categoryHosts: hosts, now: now);

    test('sans filtre, tout passe', () {
      expect([barav, cave, far].every((p) => passes(p, const ExploreFilters())), isTrue);
    });
    test('type d’établissement', () {
      const f = ExploreFilters(type: 'caviste');
      expect(passes(cave, f), isTrue);
      expect(passes(barav, f), isFalse);
    });
    test('catégorie : seuls les hôtes d’un évènement à venir', () {
      const f = ExploreFilters(eventCategory: EventCategory.soiree);
      expect(passes(barav, f, hosts: {'barav'}), isTrue);
      expect(passes(cave, f, hosts: {'barav'}), isFalse);
      expect(passes(barav, f), isFalse);
    });
    test('partenaires seulement', () {
      const f = ExploreFilters(partnersOnly: true);
      expect(passes(barav, f), isTrue);
      expect(passes(cave, f), isFalse);
    });
    test('distance max : écarte au-delà, ne retire rien sans distance', () {
      const f = ExploreFilters(maxDistanceKm: 1);
      expect(passes(barav, f), isTrue);
      expect(passes(cave, f), isFalse);
      expect(passes(far, f), isTrue);
    });
    test('ouvert maintenant : calculé depuis openingHours, sans horaires = fermé', () {
      const f = ExploreFilters(openNow: true);
      expect(passes(barav, f), isTrue);
      expect(passes(cave, f), isFalse);
      expect(placePasses(barav, f, now: DateTime(2026, 9, 21, 17)), isFalse);
    });
  });

  group('upcomingHosts', () {
    test('seuls les évènements non terminés, par catégorie', () {
      final now = DateTime(2026, 9, 21);
      final hosts = upcomingHosts([
        EventModel(id: 'a', title: 'a', category: EventCategory.soiree, establishmentId: 'barav', startAt: DateTime(2026, 10, 1)),
        EventModel(id: 'b', title: 'b', category: EventCategory.soiree, establishmentId: 'cave', startAt: DateTime(2026, 6, 1)),
        EventModel(id: 'c', title: 'c', category: EventCategory.atelier, establishmentId: 'cave', startAt: DateTime(2026, 10, 2)),
      ], now);
      expect(hosts[EventCategory.soiree], {'barav'});
      expect(hosts[EventCategory.atelier], {'cave'});
      expect(hosts[EventCategory.salon], isNull);
    });
  });

  group('buildOffers', () {
    final barav = PlaceHit(_est('barav', partner: true, rating: 4), 1200);
    final cave = PlaceHit(_est('cave', rating: 5), 300);
    final co = PlaceHit(_est('co', rating: 3), 2000);
    final margaux = WineModel(id: 'margaux', name: 'Château Margaux 2018', region: 'Bordeaux, France');

    test('regroupe par vin, lieu affiché = le plus proche, prix de ce lieu', () {
      final offers = buildOffers(
        entries: [_entry('barav', 'margaux', bottle: 12), _entry('cave', 'margaux', bottle: 14), _entry('co', 'margaux', bottle: 13)],
        catalog: {'margaux': (wine: margaux, searchCount: 3)},
        places: {for (final p in [barav, cave, co]) p.e.id: p},
      );
      expect(offers, hasLength(1));
      final o = offers.single;
      expect(o.wine.name, 'Château Margaux 2018');
      expect(o.searchCount, 3);
      expect(o.places.map((p) => p.place.e.id), ['cave', 'barav', 'co']);
      expect(o.shown.bottlePrice, 14);
    });

    test('sans position : partenaire d’abord, puis note', () {
      final offers = buildOffers(
        entries: [_entry('cave', 'margaux', bottle: 14), _entry('co', 'margaux', bottle: 13), _entry('barav', 'margaux', bottle: 12)],
        catalog: {'margaux': (wine: margaux, searchCount: 0)},
        places: {for (final p in [PlaceHit(barav.e), PlaceHit(cave.e), PlaceHit(co.e)]) p.e.id: p},
      );
      expect(offers.single.places.map((p) => p.place.e.id), ['barav', 'cave', 'co']);
    });

    test('sans position : à statut partenaire égal, Premium avant non-Premium, avant la note', () {
      final premium = PlaceHit(_est('premium', premium: true, rating: 1));
      final premiumPartner = PlaceHit(_est('premium-partner', partner: true, premium: true, rating: 1));
      final offers = buildOffers(
        entries: [for (final id in ['cave', 'premium', 'barav', 'premium-partner']) _entry(id, 'margaux', bottle: 12)],
        catalog: {'margaux': (wine: margaux, searchCount: 0)},
        places: {for (final p in [PlaceHit(barav.e), PlaceHit(cave.e), premium, premiumPartner]) p.e.id: p},
      );
      expect(offers.single.places.map((p) => p.place.e.id), ['premium-partner', 'barav', 'premium', 'cave']);
    });

    test('avec position : la distance prime encore sur Premium', () {
      final premiumFar = PlaceHit(_est('premium', premium: true), 5000);
      final offers = buildOffers(
        entries: [_entry('premium', 'margaux', bottle: 12), _entry('cave', 'margaux', bottle: 14)],
        catalog: {'margaux': (wine: margaux, searchCount: 0)},
        places: {for (final p in [premiumFar, cave]) p.e.id: p},
      );
      expect(offers.single.places.map((p) => p.place.e.id), ['cave', 'premium']);
    });

    test('identité reprise de l’entrée si le vin manque au catalogue ; lieu inconnu ignoré ; vin sans lieu retiré', () {
      final offers = buildOffers(
        entries: [_entry('barav', 'inconnu', glass: 8, name: 'Vin du pro'), _entry('fantome', 'orphelin', bottle: 20)],
        catalog: const {},
        places: {barav.e.id: barav},
      );
      expect(offers.map((o) => o.wine.name), ['Vin du pro']);
      expect(offers.single.searchCount, 0);
      expect(offers.single.shown.glassPrice, 8);
    });
  });

  group('prix', () {
    test('verre d’abord, sinon bouteille, sinon rien', () {
      expect(displayPrice(glass: 11, bottle: 40), (amount: 11.0, glass: true));
      expect(displayPrice(bottle: 12), (amount: 12.0, glass: false));
      expect(displayPrice(), isNull);
    });
    test('format français', () {
      expect(formatEuros(12), '12 €');
      expect(formatEuros(9.5), '9,50 €');
    });
  });

  group('tris', () {
    final a = PlaceHit(_est('a', name: 'Alpha', rating: 3, reviewsCount: 10), 500);
    final b = PlaceHit(_est('b', name: 'Bar Beta', partner: true, rating: 4), 2000);
    final c = PlaceHit(_est('c', name: 'Gamma', rating: 5, reviewsCount: 2));

    List<String> ids(List<PlaceHit> l) => l.map((p) => p.e.id).toList();

    test('pertinence : nom trouvé d’abord, puis partenaire, puis note', () {
      expect(ids(sortPlaces([a, c, b], ExploreSort.relevance, '')), ['b', 'c', 'a']);
      expect(ids(sortPlaces([a, c, b], ExploreSort.relevance, 'gamma')), ['c', 'b', 'a']);
    });
    test('pertinence : tout Premium avant tout non-Premium, puis partenaire, puis la note dans chaque groupe', () {
      final p = PlaceHit(_est('p', name: 'Zeta', premium: true, rating: 1));
      final pp = PlaceHit(_est('pp', name: 'Omega', partner: true, premium: true, rating: 1));
      expect(ids(sortPlaces([a, c, b, p, pp], ExploreSort.relevance, '')), ['pp', 'p', 'b', 'c', 'a']);
      // Le nom trouvé prime toujours sur Premium.
      expect(ids(sortPlaces([p, c], ExploreSort.relevance, 'gamma')), ['c', 'p']);
    });
    test('distance et note ignorent Premium', () {
      final p = PlaceHit(_est('p', name: 'Zeta', premium: true, rating: 1), 9000);
      expect(ids(sortPlaces([p, a, b], ExploreSort.distance, '')), ['a', 'b', 'p']);
      expect(ids(sortPlaces([p, a, b], ExploreSort.rating, '')), ['b', 'a', 'p']);
    });
    test('distance : plus proche d’abord, sans distance en dernier', () {
      expect(ids(sortPlaces([c, b, a], ExploreSort.distance, '')), ['a', 'b', 'c']);
    });
    test('note décroissante', () {
      expect(ids(sortPlaces([a, b, c], ExploreSort.rating, '')), ['c', 'b', 'a']);
    });

    WineOffer offer(String id, {int searchCount = 0, required List<PlaceHit> at}) => WineOffer(
          wine: WineModel(id: id, name: id),
          searchCount: searchCount,
          places: [for (final p in at) WinePlace(place: p)],
        );

    test('vins : pertinence, distance, note', () {
      final x = offer('xérès', searchCount: 1, at: [c]);
      final y = offer('ynnis', searchCount: 5, at: [a]);
      final z = offer('zinfandel', at: [b, a]);
      List<String> names(List<WineOffer> l) => l.map((o) => o.wine.id).toList();
      expect(names(sortOffers([x, y, z], ExploreSort.relevance, '')), ['ynnis', 'xérès', 'zinfandel']);
      expect(names(sortOffers([x, y, z], ExploreSort.relevance, 'zinfandel')), ['zinfandel', 'ynnis', 'xérès']);
      expect(names(sortOffers([x, y, z], ExploreSort.distance, '')), ['ynnis', 'zinfandel', 'xérès']);
      expect(names(sortOffers([x, y, z], ExploreSort.rating, '')), ['xérès', 'zinfandel', 'ynnis']);
    });
    test('photo du vin : catalogue, sinon photo de la carte du pro, sinon photo de l’établissement', () {
      expect(WineOffer(wine: WineModel(id: 'w', name: 'w', image: 'cat'), places: [WinePlace(place: a, image: 'carte')]).photo, 'cat');
      expect(WineOffer(wine: WineModel(id: 'w', name: 'w'), places: [WinePlace(place: a), WinePlace(place: b, image: 'carte')]).photo, 'carte');
      expect(WineOffer(wine: WineModel(id: 'w', name: 'w'), places: [WinePlace(place: a)]).photo, a.e.thumbnailUrl);
    });
    test('vins : celui d’un établissement Premium passe avant les autres en pertinence seulement', () {
      final pro = PlaceHit(_est('pro', name: 'Zeta', premium: true, rating: 1), 9000);
      final plain = offer('ynnis', searchCount: 5, at: [a]);
      final premium = offer('xérès', searchCount: 0, at: [pro]);
      List<String> names(List<WineOffer> l) => l.map((o) => o.wine.id).toList();
      expect(names(sortOffers([plain, premium], ExploreSort.relevance, '')), ['xérès', 'ynnis']);
      expect(names(sortOffers([plain, premium], ExploreSort.distance, '')), ['ynnis', 'xérès']);
    });
  });

  group('weekendOf', () {
    test('en semaine : le week-end à venir', () {
      final w = weekendOf(DateTime(2026, 9, 23, 10)); // mercredi
      expect(w.start, DateTime(2026, 9, 26));
      expect(w.end, DateTime(2026, 9, 28));
    });
    test('samedi et dimanche : le week-end en cours', () {
      expect(weekendOf(DateTime(2026, 9, 26, 15)).start, DateTime(2026, 9, 26));
      expect(weekendOf(DateTime(2026, 9, 27, 23)).start, DateTime(2026, 9, 26));
      expect(weekendOf(DateTime(2026, 9, 27, 23)).end, DateTime(2026, 9, 28));
    });
  });

  group('promotions', () {
    ExplorePromotion promo(String id, {String est = 'barav', DateTime? startAt, DateTime? validUntil}) =>
        ExplorePromotion(promo: PromotionModel(id: id, title: id, establishmentId: est), startAt: startAt, validUntil: validUntil);
    final now = DateTime(2026, 9, 23, 10);

    test('active : dates absentes tolérées, programmée et expirée écartées', () {
      expect(promo('a').isActiveAt(now), isTrue);
      expect(promo('b', validUntil: DateTime(2026, 12, 31)).isActiveAt(now), isTrue);
      expect(promo('c', validUntil: DateTime(2026, 7, 1)).isActiveAt(now), isFalse);
      expect(promo('d', startAt: DateTime(2026, 10, 1)).isActiveAt(now), isFalse);
    });

    test('activePromotions : établissement visible seulement, fin la plus proche d’abord', () {
      final places = {'barav': PlaceHit(_est('barav'))};
      final list = activePromotions([
        promo('tard', validUntil: DateTime(2026, 12, 31)),
        promo('sans-fin'),
        promo('tot', validUntil: DateTime(2026, 10, 1)),
        promo('cachee', est: 'prive'),
      ], places, now);
      expect(list.map((p) => p.promo.id), ['tot', 'tard', 'sans-fin']);
    });

    test('bannerCounts : fenêtre du week-end et rayon de 30 km', () {
      final places = {'barav': PlaceHit(_est('barav'), 1000), 'loin': PlaceHit(_est('loin'), 80000)};
      EventModel ev(String id, DateTime start, {String est = 'barav'}) => EventModel(id: id, title: id, establishmentId: est, startAt: start);
      final events = [
        ev('samedi', DateTime(2026, 9, 26, 19)),
        ev('dimanche', DateTime(2026, 9, 27, 11)),
        ev('lundi', DateTime(2026, 9, 28, 19)),
        ev('loin', DateTime(2026, 9, 26, 19), est: 'loin'),
      ];
      final promos = [
        promo('a-cheval', validUntil: DateTime(2026, 9, 26, 12)),
        promo('finie-vendredi', validUntil: DateTime(2026, 9, 25)),
        promo('apres', startAt: DateTime(2026, 9, 29)),
        promo('loin', est: 'loin'),
      ];
      expect(bannerCounts(events: events, promotions: promos, places: places, hasPosition: true, now: now), (events: 2, promos: 1));
      expect(bannerCounts(events: events, promotions: promos, places: places, hasPosition: false, now: now), (events: 3, promos: 2));
    });
  });

  group('carte', () {
    EstablishmentModel at(String id, double? lat, double? lng) =>
        EstablishmentModel(id: id, name: id, lat: lat, lng: lng, visible: true);
    final a = PlaceHit(at('a', 48.86, 2.36)), b = PlaceHit(at('b', 48.87, 2.37)), sans = PlaceHit(at('sans', null, null));

    // la carte n'affiche pas les onglets ; ses épingles sont toujours les établissements du résultat.
    test('les établissements du résultat, dédoublonnés, sans ceux qui n’ont pas de coordonnées', () {
      expect(mapPlaces([a, sans, b, a]).map((p) => p.e.id), ['a', 'b']);
    });
    test('une fiche aux coordonnées (0, 0) n’a pas de position : pas d’épingle', () {
      expect(mapPlaces([a, PlaceHit(at('zero', 0, 0))]).map((p) => p.e.id), ['a']);
    });
    test('cible du cadrage : la position si connue et recherche vide, sinon l’emprise (null)', () {
      expect(mapFocus(query: '', pos: (48.85, 2.35)), (48.85, 2.35));
      expect(mapFocus(query: '  ', pos: (48.85, 2.35)), (48.85, 2.35));
      expect(mapFocus(query: 'cave', pos: (48.85, 2.35)), isNull);
      expect(mapFocus(query: '', pos: null), isNull);
    });
    test('emprise des points ; aucune sans point', () {
      expect(boundsOf(const []), isNull);
      expect(boundsOf(const [(48.86, 2.36), (48.87, 2.34), (48.85, 2.37)]), (south: 48.85, west: 2.34, north: 48.87, east: 2.37));
    });
  });

  group('classements de la découverte', () {
    test('mustSee : partenaire, puis note, puis nombre d’avis, plafonné', () {
      final list = mustSee([
        PlaceHit(_est('a', rating: 5, reviewsCount: 1)),
        PlaceHit(_est('b', rating: 4, partner: true)),
        PlaceHit(_est('c', rating: 5, reviewsCount: 9)),
      ], max: 2);
      expect(list.map((p) => p.e.id), ['b', 'c']);
    });
    test('mustSee : à statut partenaire égal, Premium avant non-Premium, avant la note', () {
      final list = mustSee([
        PlaceHit(_est('a', rating: 5)),
        PlaceHit(_est('b', rating: 1, premium: true)),
        PlaceHit(_est('c', rating: 1, partner: true)),
        PlaceHit(_est('d', rating: 1, partner: true, premium: true)),
      ]);
      expect(list.map((p) => p.e.id), ['d', 'c', 'b', 'a']);
    });
    test('mostSearched : searchCount, puis nombre de lieux, puis nom', () {
      final p = PlaceHit(_est('p'));
      WineOffer o(String name, int count, int places) =>
          WineOffer(wine: WineModel(id: name, name: name), searchCount: count, places: [for (var i = 0; i < places; i++) WinePlace(place: p)]);
      final list = mostSearched([o('b', 0, 1), o('a', 0, 1), o('c', 0, 3), o('d', 2, 1)]);
      expect(list.map((w) => w.wine.name), ['d', 'c', 'a', 'b']);
    });
  });
}
