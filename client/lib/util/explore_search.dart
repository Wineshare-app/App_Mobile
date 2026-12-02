import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare/util/opening_hours.dart';

/// Logique d'Explorer (spec § 2 et § 3.4), sans Firestore ni traduction : recherche, filtres, tris,
/// regroupement des vins par lieu, fenêtre du week-end et compteurs de la bannière.
/// Tout se fait en mémoire, sur les collections chargées en entier.

/// Rayon de la bannière « ce week-end » quand la position est connue.
const double kBannerRadiusKm = 30;

enum ExploreSort { relevance, distance, rating }

@immutable
class ExploreFilters {
  final String query;
  final ExploreSort sort;
  /// `'bar'` | `'caviste'` ; null = tous.
  final String? type;
  final EventCategory? eventCategory;
  /// null = sans limite. Sans position connue, le filtre ne retire rien.
  final double? maxDistanceKm;
  final bool partnersOnly;
  final bool openNow;

  const ExploreFilters({
    this.query = '',
    this.sort = ExploreSort.relevance,
    this.type,
    this.eventCategory,
    this.maxDistanceKm,
    this.partnersOnly = false,
    this.openNow = false,
  });

  bool get hasSheetFilters =>
      sort != ExploreSort.relevance || type != null || eventCategory != null || maxDistanceKm != null || partnersOnly || openNow;

  /// « Réinitialiser » : les critères de la feuille, pas la recherche.
  ExploreFilters cleared() => ExploreFilters(query: query);

  ExploreFilters copyWith({
    String? query,
    ExploreSort? sort,
    Object? type = _keep,
    Object? eventCategory = _keep,
    Object? maxDistanceKm = _keep,
    bool? partnersOnly,
    bool? openNow,
  }) =>
      ExploreFilters(
        query: query ?? this.query,
        sort: sort ?? this.sort,
        type: type == _keep ? this.type : type as String?,
        eventCategory: eventCategory == _keep ? this.eventCategory : eventCategory as EventCategory?,
        maxDistanceKm: maxDistanceKm == _keep ? this.maxDistanceKm : maxDistanceKm as double?,
        partnersOnly: partnersOnly ?? this.partnersOnly,
        openNow: openNow ?? this.openNow,
      );

  static const Object _keep = Object();
}

/// Un établissement et sa distance à l'utilisateur (null sans position ou sans coordonnées).
@immutable
class PlaceHit {
  final EstablishmentModel e;
  final double? distanceMeters;
  const PlaceHit(this.e, [this.distanceMeters]);
}

/// Entrée `establishments/{establishmentId}/wineList/{entryId}` (carte des vins du pro).
@immutable
class WineListEntry {
  final String establishmentId, entryId, wineId, name, region, appellation, country;
  final double? glassPrice, bottlePrice;
  final String? image;
  final int rank;

  const WineListEntry({
    required this.establishmentId,
    required this.entryId,
    this.wineId = '',
    required this.name,
    this.region = '',
    this.appellation = '',
    this.country = '',
    this.glassPrice,
    this.bottlePrice,
    this.image,
    this.rank = 0,
  });

  /// Lecture tolérante : un champ manquant ou mal typé ne fait jamais lever.
  factory WineListEntry.fromMap(String establishmentId, String entryId, Map<String, dynamic> d) {
    String str(Object? v) => v is String ? v : '';
    double? price(Object? v) => v is num && v > 0 ? v.toDouble() : null;
    return WineListEntry(
      establishmentId: establishmentId,
      entryId: entryId,
      wineId: str(d['wineId']),
      name: str(d['name']),
      region: str(d['region']),
      appellation: str(d['appellation']),
      country: str(d['country']),
      glassPrice: price(d['glassPrice']),
      bottlePrice: price(d['bottlePrice']),
      image: str(d['image']).isEmpty ? null : str(d['image']),
      rank: d['rank'] is num ? (d['rank'] as num).toInt() : 0,
    );
  }

  /// Clé de regroupement : le vin du catalogue, ou l'entrée seule si elle n'en référence aucun.
  String get key => wineId.isNotEmpty ? wineId : 'entry:$establishmentId/$entryId';
}

/// Un lieu où l'on trouve un vin, avec ses prix sur cette carte.
@immutable
class WinePlace {
  final PlaceHit place;
  final double? glassPrice, bottlePrice;
  final String? image;
  final int rank;
  const WinePlace({required this.place, this.glassPrice, this.bottlePrice, this.image, this.rank = 0});
}

/// Un vin et ses lieux, ordonnés : le premier est le lieu affiché (« Disponible chez … »).
@immutable
class WineOffer {
  final WineModel wine;
  final int searchCount;
  final List<WinePlace> places;
  const WineOffer({required this.wine, this.searchCount = 0, required this.places});

  WinePlace get shown => places.first;

  /// Photo du vin : celle du catalogue, sinon celle que le pro a mise sur sa carte (lieu affiché d'abord, puis les autres
  /// lieux), sinon la photo de l'établissement affiché.
  String? get photo => wine.image ?? places.map((p) => p.image).whereType<String>().firstOrNull ?? shown.place.e.thumbnailUrl;

  /// Le même vin réduit aux lieux qui passent [keep] ; `null` s'il n'en reste aucun.
  WineOffer? keepPlaces(bool Function(PlaceHit) keep) {
    final kept = places.where((p) => keep(p.place)).toList();
    return kept.isEmpty ? null : WineOffer(wine: wine, searchCount: searchCount, places: kept);
  }
}

/// `promotions/{id}` avec ses dates, que `PromotionModel` de commun ne porte pas.
@immutable
class ExplorePromotion {
  final PromotionModel promo;
  final DateTime? startAt, validUntil;
  const ExplorePromotion({required this.promo, this.startAt, this.validUntil});

  /// Lecture tolérante d'un document brut ; `null` s'il est illisible.
  static ExplorePromotion? fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      final d = doc.data() ?? const {};
      DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
      return ExplorePromotion(promo: PromotionModel.fromDoc(doc), startAt: date(d['startAt']), validUntil: date(d['validUntil']));
    } catch (e) {
      debugPrint('promotion ${doc.id} ignorée: $e');
      return null;
    }
  }

  bool isActiveAt(DateTime t) => (startAt == null || !startAt!.isAfter(t)) && (validUntil == null || !validUntil!.isBefore(t));

  /// Valable à un moment de [from, to).
  bool overlaps(DateTime from, DateTime to) => (startAt == null || startAt!.isBefore(to)) && (validUntil == null || !validUntil!.isBefore(from));
}

// ---- Recherche

/// `normalize` de commun (minuscules, sans accents), plus : apostrophes typographiques (le clavier
/// iOS les insère d'office) ramenées à « ' », traits d'union et tirets traités comme des espaces,
/// ligatures « œ » / « æ » dépliées. « cave d’or » trouve « La Cave d'Or », « saint emilion » trouve
/// « Saint-Émilion », « coeur » trouve « Cœur ».
String _fold(String s) => normalize(s)
    .replaceAll(RegExp('[’‘ʼ`´]'), "'")
    .replaceAll(RegExp('[-‐‑‒–—]'), ' ')
    .replaceAll('œ', 'oe')
    .replaceAll('æ', 'ae');

/// Chaque groupe séparé par une virgule est une alternative ; dans un groupe, tous les mots
/// doivent être contenus, dans n'importe quel ordre. Casse, accents et ponctuation ci-dessus ignorés.
bool matchesQuery(String query, String text) {
  final groups = _fold(query)
      .split(',')
      .map((g) => g.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList())
      .where((g) => g.isNotEmpty)
      .toList();
  if (groups.isEmpty) return true;
  final t = _fold(text);
  return groups.any((g) => g.every(t.contains));
}

/// Identifiants renvoyés par la recherche externe (Algolia) pour [query]. Ils S'AJOUTENT au filtre local
/// (fautes de frappe, synonymes) sans jamais rien retirer de ce qu'il trouve : l'index peut être neuf, en
/// retard ou plafonné, et seul le filtre local comprend les alternatives à virgule ou une requête à cheval
/// entre un vin et son lieu. Sans [ExploreMatch] (recherche indisponible, requête trop courte) : filtre local seul.
@immutable
class ExploreMatch {
  final String query;
  final Set<String> establishmentIds, wineIds;
  const ExploreMatch({required this.query, required this.establishmentIds, required this.wineIds});
}

/// Cet établissement correspond-il à la recherche ?
bool placeMatches(String query, PlaceHit p, String typeLabel, {ExploreMatch? match}) =>
    (match?.establishmentIds.contains(p.e.id) ?? false) || matchesQuery(query, placeText(p.e, typeLabel));

/// Ce vin correspond-il à la recherche ? Par son texte (nom, région, lieux), ou avec [match] par son
/// identifiant ou par un de ses lieux trouvé même avec une faute (§ 3.4, « Le Barav » dans l'onglet Vins).
bool offerMatches(String query, WineOffer o, {ExploreMatch? match}) =>
    (match != null && (match.wineIds.contains(o.wine.id) || o.places.any((p) => match.establishmentIds.contains(p.place.e.id)))) ||
    matchesQuery(query, wineText(o.wine, o.places.map((p) => p.place.e)));

/// Texte cherché d'un établissement : nom, type (« Bar à vin »), ville, code postal, région, département, pays, adresse,
/// tags (Premium seulement : ailleurs ils sont invisibles, une fiche ne doit pas sortir pour un tag qu'on ne voit pas).
/// Le code d'un département se trouve dans le code postal (« 69 » trouve 69002).
String placeText(EstablishmentModel e, String typeLabel) =>
    [e.name, typeLabel, e.city, e.postalCode, e.region, e.department, e.country, e.address, if (e.premium) ...e.tags].join(' ');

/// Texte cherché d'un vin : identité, puis nom et ville de chacun de ses lieux.
String wineText(WineModel w, Iterable<EstablishmentModel> places) =>
    [w.name, w.region, w.appellation, for (final p in places) '${p.name} ${p.city}'].join(' ');

/// Pastilles de la carte établissement : le libellé du type, puis le 1er tag qui ne le répète
/// pas (casse, accents et ponctuation ignorés) ; sans type connu, les 2 premiers tags. 2 au plus.
List<String> cardChips(String typeLabel, List<String> tags) {
  if (typeLabel.isEmpty) return tags.take(2).toList();
  final type = _fold(typeLabel);
  final tag = tags.where((t) => _fold(t) != type).firstOrNull;
  return [typeLabel, if (tag != null) tag];
}

// ---- Filtres

/// Établissements qui organisent un évènement non terminé, par catégorie (filtre « Catégorie »).
Map<EventCategory, Set<String>> upcomingHosts(List<EventModel> events, DateTime now) {
  final out = <EventCategory, Set<String>>{};
  for (final e in events) {
    if (e.isPast(now) || e.establishmentId.isEmpty) continue;
    out.putIfAbsent(e.category, () => {}).add(e.establishmentId);
  }
  return out;
}

/// Prédicat unique de la feuille « Filtrer ». [categoryHosts] = hôtes de la catégorie choisie.
bool placePasses(PlaceHit p, ExploreFilters f, {Set<String>? categoryHosts, required DateTime now}) {
  final e = p.e;
  if (f.type != null && e.type != f.type) return false;
  if (f.eventCategory != null && !(categoryHosts?.contains(e.id) ?? false)) return false;
  if (f.partnersOnly && !e.partner) return false;
  final d = p.distanceMeters;
  if (f.maxDistanceKm != null && d != null && d > f.maxDistanceKm! * 1000) return false;
  // Sans horaires, un lieu n'est jamais « ouvert maintenant » : on n'affirme pas ce qu'on ne sait pas.
  if (f.openNow && !OpeningHours.isOpenAt(e.openingHours, now: now)) return false;
  return true;
}

/// Établissements et distances ; sans position, toutes les distances sont nulles.
List<PlaceHit> placeHits(List<EstablishmentModel> all, (double, double)? position) => [
      for (final e in all)
        PlaceHit(e, position == null || e.lat == null || e.lng == null ? null : distanceMeters(position.$1, position.$2, e.lat!, e.lng!)),
    ];

// ---- Vins

/// Ordre des lieux d'un vin : le plus proche si la position est connue, sinon partenaire,
/// puis Premium, puis meilleure note, puis nom.
int _placeOrder(PlaceHit a, PlaceHit b) {
  final da = a.distanceMeters, db = b.distanceMeters;
  if (da != null || db != null) {
    if (da == null) return 1;
    if (db == null) return -1;
    final c = da.compareTo(db);
    if (c != 0) return c;
  }
  if (a.e.partner != b.e.partner) return a.e.partner ? -1 : 1;
  if (a.e.premium != b.e.premium) return a.e.premium ? -1 : 1;
  final r = b.e.rating.compareTo(a.e.rating);
  return r != 0 ? r : a.e.name.compareTo(b.e.name);
}

/// Regroupe les entrées de carte par vin. Un lieu absent de [places] (non visible) est ignoré ;
/// un vin sans lieu disparaît. Identité : le catalogue `wines`, sinon la première entrée.
List<WineOffer> buildOffers({
  required List<WineListEntry> entries,
  required Map<String, ({WineModel wine, int searchCount})> catalog,
  required Map<String, PlaceHit> places,
}) {
  final groups = <String, List<WineListEntry>>{};
  for (final e in entries) {
    if (places.containsKey(e.establishmentId)) groups.putIfAbsent(e.key, () => []).add(e);
  }
  final offers = <WineOffer>[];
  for (final MapEntry(key: key, value: list) in groups.entries) {
    final first = list.first;
    final known = catalog[first.wineId];
    final wine = known?.wine ??
        WineModel(id: key, name: first.name, region: first.region, appellation: first.appellation, country: first.country, image: first.image);
    if (wine.name.isEmpty) continue;
    final seen = <String>{};
    final winePlaces = [
      for (final e in list)
        if (seen.add(e.establishmentId))
          WinePlace(place: places[e.establishmentId]!, glassPrice: e.glassPrice, bottlePrice: e.bottlePrice, image: e.image, rank: e.rank),
    ]..sort((a, b) => _placeOrder(a.place, b.place));
    offers.add(WineOffer(wine: wine, searchCount: known?.searchCount ?? 0, places: winePlaces));
  }
  return offers;
}

// ---- Tris

double? _minDistance(WineOffer o) {
  double? best;
  for (final p in o.places) {
    final d = p.place.distanceMeters;
    if (d != null && (best == null || d < best)) best = d;
  }
  return best;
}

double _maxRating(WineOffer o) => o.places.fold(0, (m, p) => p.place.e.rating > m ? p.place.e.rating : m);

int _nullsLast(double? a, double? b) => a == null ? (b == null ? 0 : 1) : (b == null ? -1 : a.compareTo(b));

/// Pertinence (pas de moteur) : nom trouvé d'abord, puis Premium (tout abonné avant tout non-abonné), puis partenaires, puis note.
List<PlaceHit> sortPlaces(List<PlaceHit> list, ExploreSort sort, String query) {
  int byName(PlaceHit a, PlaceHit b) => a.e.name.compareTo(b.e.name);
  final out = [...list];
  switch (sort) {
    case ExploreSort.relevance:
      final named = {for (final p in list) p.e.id: matchesQuery(query, p.e.name)};
      out.sort((a, b) {
        if (named[a.e.id] != named[b.e.id]) return named[a.e.id]! ? -1 : 1;
        if (a.e.premium != b.e.premium) return a.e.premium ? -1 : 1;
        if (a.e.partner != b.e.partner) return a.e.partner ? -1 : 1;
        final r = b.e.rating.compareTo(a.e.rating);
        return r != 0 ? r : byName(a, b);
      });
    case ExploreSort.distance:
      out.sort((a, b) {
        final c = _nullsLast(a.distanceMeters, b.distanceMeters);
        return c != 0 ? c : byName(a, b);
      });
    case ExploreSort.rating:
      out.sort((a, b) {
        final r = b.e.rating.compareTo(a.e.rating);
        if (r != 0) return r;
        final n = b.e.reviewsCount.compareTo(a.e.reviewsCount);
        return n != 0 ? n : byName(a, b);
      });
  }
  return out;
}

/// Vins : pertinence = nom trouvé, puis vin d'un établissement Premium, puis `searchCount`, puis nombre de lieux ; distance = lieu le plus
/// proche ; note = meilleur lieu.
List<WineOffer> sortOffers(List<WineOffer> list, ExploreSort sort, String query) {
  int byName(WineOffer a, WineOffer b) => a.wine.name.compareTo(b.wine.name);
  final out = [...list];
  switch (sort) {
    case ExploreSort.relevance:
      final named = {for (final o in list) o.wine.id: matchesQuery(query, o.wine.name)};
      out.sort((a, b) {
        if (named[a.wine.id] != named[b.wine.id]) return named[a.wine.id]! ? -1 : 1;
        // Un vin proposé par un établissement Premium passe avant tout vin qui n'en a aucun (comme pour les lieux).
        final pa = a.places.any((p) => p.place.e.premium), pb = b.places.any((p) => p.place.e.premium);
        if (pa != pb) return pa ? -1 : 1;
        final s = b.searchCount.compareTo(a.searchCount);
        if (s != 0) return s;
        final n = b.places.length.compareTo(a.places.length);
        return n != 0 ? n : byName(a, b);
      });
    case ExploreSort.distance:
      out.sort((a, b) {
        final c = _nullsLast(_minDistance(a), _minDistance(b));
        return c != 0 ? c : byName(a, b);
      });
    case ExploreSort.rating:
      out.sort((a, b) {
        final r = _maxRating(b).compareTo(_maxRating(a));
        return r != 0 ? r : byName(a, b);
      });
  }
  return out;
}

// ---- Découverte

/// Du samedi 00:00 au lundi 00:00 (heure locale) : le week-end à venir en semaine, celui en cours
/// le samedi et le dimanche. `DateTime(y, m, d + n)` plutôt que `add` : insensible aux changements d'heure.
({DateTime start, DateTime end}) weekendOf(DateTime now) {
  final delta = switch (now.weekday) { DateTime.sunday => -1, DateTime.saturday => 0, final wd => DateTime.saturday - wd };
  final start = DateTime(now.year, now.month, now.day + delta);
  return (start: start, end: DateTime(start.year, start.month, start.day + 2));
}

/// Promotions actives d'établissements visibles, la fin la plus proche d'abord (sans fin en dernier).
List<ExplorePromotion> activePromotions(List<ExplorePromotion> all, Map<String, PlaceHit> places, DateTime now) =>
    all.where((p) => p.isActiveAt(now) && places.containsKey(p.promo.establishmentId)).toList()
      ..sort((a, b) => (a.validUntil ?? DateTime(9999)).compareTo(b.validUntil ?? DateTime(9999)));

/// « N évènements • N promos ce week-end » : évènements qui commencent dans la fenêtre et promotions
/// valables à un moment de ce qu'il en reste, chez un établissement visible, à ≤ 30 km si la position est connue.
({int events, int promos}) bannerCounts({
  required List<EventModel> events,
  required List<ExplorePromotion> promotions,
  required Map<String, PlaceHit> places,
  required bool hasPosition,
  required DateTime now,
}) {
  final w = weekendOf(now);
  bool near(String estId) {
    final p = places[estId];
    if (p == null) return false;
    if (!hasPosition) return true;
    final d = p.distanceMeters;
    return d != null && d <= kBannerRadiusKm * 1000;
  }

  final from = now.isAfter(w.start) ? now : w.start;
  final nEvents = events.where((e) {
    final s = e.startAt;
    return s != null && !e.isPast(now) && !s.isBefore(w.start) && s.isBefore(w.end) && near(e.establishmentId);
  }).length;
  final nPromos = promotions.where((p) => p.overlaps(from, w.end) && near(p.promo.establishmentId)).length;
  return (events: nEvents, promos: nPromos);
}

/// « Adresses incontournables » : partenaires, puis Premium, puis note, puis nombre d'avis.
List<PlaceHit> mustSee(List<PlaceHit> all, {int max = 10}) {
  final out = [...all]
    ..sort((a, b) {
      if (a.e.partner != b.e.partner) return a.e.partner ? -1 : 1;
      if (a.e.premium != b.e.premium) return a.e.premium ? -1 : 1;
      final r = b.e.rating.compareTo(a.e.rating);
      if (r != 0) return r;
      final n = b.e.reviewsCount.compareTo(a.e.reviewsCount);
      return n != 0 ? n : a.e.name.compareTo(b.e.name);
    });
  return out.take(max).toList();
}

/// Vins affichés d'un coup dans l'Explorer ; « Afficher plus » en ajoute autant.
const int kExploreWinePage = 5;

/// « Vins les plus recherchés » : `searchCount`, puis nombre de lieux, puis nom.
List<WineOffer> mostSearched(List<WineOffer> all, {int max = 5}) {
  final out = [...all]
    ..sort((a, b) {
      final s = b.searchCount.compareTo(a.searchCount);
      if (s != 0) return s;
      final n = b.places.length.compareTo(a.places.length);
      return n != 0 ? n : a.wine.name.compareTo(b.wine.name);
    });
  return out.take(max).toList();
}

// ---- Carte (p-044)

/// Épingles : toujours les établissements du résultat, quel que soit l'onglet, que la carte
/// n'affiche pas ; dédoublonnés, dans l'ordre ; sans coordonnées (ou à (0, 0) : position non
/// renseignée, golfe de Guinée), pas d'épingle.
List<PlaceHit> mapPlaces(List<PlaceHit> places) {
  final seen = <String>{};
  return [
    for (final p in places)
      if (p.e.lat != null && p.e.lng != null && !(p.e.lat == 0 && p.e.lng == 0) && seen.add(p.e.id)) p,
  ];
}

/// Cible du cadrage de la carte : la position du téléphone si elle est connue et qu'aucun texte n'est
/// saisi ; `null` sinon (emprise des épingles, ou Paris sans épingle).
(double, double)? mapFocus({required String query, required (double, double)? pos}) => query.trim().isEmpty ? pos : null;

/// Emprise (sud-ouest / nord-est) des points ; `null` sans point.
({double south, double west, double north, double east})? boundsOf(List<(double, double)> points) {
  if (points.isEmpty) return null;
  var (south, west) = points.first;
  var (north, east) = points.first;
  for (final (lat, lng) in points.skip(1)) {
    if (lat < south) south = lat;
    if (lat > north) north = lat;
    if (lng < west) west = lng;
    if (lng > east) east = lng;
  }
  return (south: south, west: west, north: north, east: east);
}
