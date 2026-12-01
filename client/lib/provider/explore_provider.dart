import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/search_provider.dart';
import 'package:wineshare/repository/search_gateway.dart';
import 'package:wineshare/util/explore_labels.dart';
import 'package:wineshare/util/explore_search.dart';

/// Nombre de dégustations du carrousel de la découverte (p-040).
const int kExploreTastings = 10;

/// Lectures brutes d'Explorer que les repositories de commun ne font pas : la carte des vins par
/// groupe de collections, `searchCount` du catalogue et les dates des promotions.
class ExploreReader {
  final FirebaseFirestore _db;
  ExploreReader([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Fiches publiées. Filtrées PAR LA REQUÊTE et non après coup : la règle prévue (spec § 2.6) ne
  /// laisse lire que `visible == true`, et Firestore refuse en bloc une requête qui pourrait renvoyer
  /// un document interdit. Égalité sur un seul champ : index automatique.
  Future<List<EstablishmentModel>> establishments() async {
    final snap = await _db.collection(FsCollections.establishments).where('visible', isEqualTo: true).get();
    return snap.docs.map((d) {
      try {
        return EstablishmentModel.fromDoc(d);
      } catch (e) {
        debugPrint('établissement ${d.id} ignoré: $e');
        return null;
      }
    }).whereType<EstablishmentModel>().toList();
  }

  /// Toutes les entrées de carte, chaque établissement retrouvé par le parent du document.
  Future<List<WineListEntry>> wineEntries() async {
    final snap = await _db.collectionGroup('wineList').get();
    return [
      for (final d in snap.docs)
        if (d.reference.parent.parent case final est?) WineListEntry.fromMap(est.id, d.id, d.data()),
    ];
  }

  /// Catalogue `wines` : identité + `searchCount` (absent = 0), qu'ignore `WineModel`.
  Future<Map<String, ({WineModel wine, int searchCount})>> catalog() async {
    final snap = await _db.collection(FsCollections.wines).get();
    final out = <String, ({WineModel wine, int searchCount})>{};
    for (final d in snap.docs) {
      try {
        final n = d.data()['searchCount'];
        out[d.id] = (wine: WineModel.fromDoc(d), searchCount: n is num ? n.toInt() : 0);
      } catch (e) {
        debugPrint('vin ${d.id} ignoré: $e');
      }
    }
    return out;
  }

  Future<List<ExplorePromotion>> promotions() async {
    final snap = await _db.collection(FsCollections.promotions).get();
    return snap.docs.map(ExplorePromotion.fromDoc).whereType<ExplorePromotion>().toList();
  }

  Future<ExplorePromotion?> promotion(String id) async {
    final doc = await _db.collection(FsCollections.promotions).doc(id).get();
    return doc.exists ? ExplorePromotion.fromDoc(doc) : null;
  }

  /// « Vins les plus recherchés » (spec § 2.4) : +1 sur ce seul champ.
  Future<void> incrementSearch(String wineId) =>
      _db.collection(FsCollections.wines).doc(wineId).update({'searchCount': FieldValue.increment(1)});
}

final exploreReaderProvider = Provider((_) => ExploreReader());

@immutable
class ExploreData {
  /// Fiches publiées seulement (`visible == true`).
  final List<EstablishmentModel> establishments;
  final List<WineListEntry> entries;
  final Map<String, ({WineModel wine, int searchCount})> catalog;
  final List<EventModel> events;
  final List<ExplorePromotion> promotions;
  const ExploreData({required this.establishments, required this.entries, required this.catalog, required this.events, required this.promotions});
}

Future<T> _safe<T>(Future<T> Function() run, T fallback, String label) async {
  try {
    return await run();
  } catch (e) {
    debugPrint('explorer — $label indisponible: $e');
    return fallback;
  }
}

/// Plafond d'affichage des cartes dans la recherche, même règle que la fiche (`WineListReader.forEstablishment`) : les
/// `kFreeWineDisplay` premiers vins dans l'ordre du pro (`rank`), sauf pour un établissement Premium (CDC : « l'affichage est
/// limité s'il n'est pas un établissement partenaire » ; décision du 23/09 : un partenaire non Premium reste plafonné).
/// Un vin hors plafond ne doit apparaître nulle part, ni dans les résultats ni dans « Disponible chez ». L'ordre des entrées
/// reçues est conservé.
List<WineListEntry> capWineEntries(List<WineListEntry> entries, List<EstablishmentModel> establishments) {
  final premium = {for (final e in establishments) if (e.premium) e.id};
  final capped = <String, List<WineListEntry>>{};
  for (final e in entries) {
    if (!premium.contains(e.establishmentId)) (capped[e.establishmentId] ??= []).add(e);
  }
  final kept = <WineListEntry>{};
  for (final list in capped.values) {
    list.sort((a, b) => a.rank != b.rank ? a.rank.compareTo(b.rank) : a.entryId.compareTo(b.entryId));
    kept.addAll(list.take(kFreeWineDisplay));
  }
  return [for (final e in entries) if (premium.contains(e.establishmentId) || kept.contains(e)) e];
}

/// Un seul chargement : les établissements sont indispensables (leur échec = état d'erreur), les
/// autres sources vident seulement leur partie.
final exploreDataProvider = FutureProvider.autoDispose<ExploreData>((ref) async {
  final reader = ref.watch(exploreReaderProvider);
  final entries = _safe(reader.wineEntries, const <WineListEntry>[], 'carte des vins');
  final catalog = _safe(reader.catalog, const <String, ({WineModel wine, int searchCount})>{}, 'catalogue');
  final events = _safe(ref.watch(eventRepositoryProvider).fetchAll, const <EventModel>[], 'évènements');
  final promotions = _safe(reader.promotions, const <ExplorePromotion>[], 'promotions');
  final establishments = await reader.establishments();
  return ExploreData(
    establishments: establishments,
    entries: capWineEntries(await entries, establishments),
    catalog: await catalog,
    events: await events,
    promotions: await promotions,
  );
});

/// Dernière position connue ; à défaut, une position fraîche en précision basse si la permission
/// est DÉJÀ accordée. Explorer ne demande jamais la permission.
final explorePositionProvider = FutureProvider.autoDispose<(double, double)?>((ref) async {
  final last = await ref.watch(lastKnownPositionProvider)();
  if (last != null) return last;
  try {
    final perm = await Geolocator.checkPermission();
    if (perm != LocationPermission.always && perm != LocationPermission.whileInUse) return null;
    final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 8)));
    return (p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
});

/// Ville du téléphone pour « à Marseille » (géocodage inverse, réseau requis) ; `null` sinon.
final exploreCityProvider = FutureProvider.autoDispose<String?>((ref) async {
  final pos = await ref.watch(explorePositionProvider.future);
  if (pos == null) return null;
  try {
    await setLocaleIdentifier('fr_FR');
    for (final m in await placemarkFromCoordinates(pos.$1, pos.$2)) {
      final city = (m.locality?.isNotEmpty ?? false) ? m.locality : m.subAdministrativeArea;
      if (city != null && city.isNotEmpty) return city;
    }
  } catch (e) {
    debugPrint('explorer — ville indisponible: $e');
  }
  return null;
});

final exploreFiltersProvider = StateProvider.autoDispose<ExploreFilters>((_) => const ExploreFilters());

/// Lieux visibles avec leur distance, par id.
final _placesProvider = Provider.autoDispose<Map<String, PlaceHit>>((ref) {
  final data = ref.watch(exploreDataProvider).value;
  if (data == null) return const {};
  final pos = ref.watch(explorePositionProvider).value;
  return {for (final p in placeHits(data.establishments, pos)) p.e.id: p};
});

final _offersProvider = Provider.autoDispose<List<WineOffer>>((ref) {
  final data = ref.watch(exploreDataProvider).value;
  if (data == null) return const [];
  return buildOffers(entries: data.entries, catalog: data.catalog, places: ref.watch(_placesProvider));
});

/// Identifiants que la recherche (Algolia) trouve pour le texte saisi. Demandés [kSearchDebounce] après
/// la dernière frappe (une nouvelle frappe annule l'attente : pas d'appel par frappe), seulement à partir
/// de [kSearchMinChars] caractères. `null` = pas (encore) de réponse utilisable : recherche indisponible,
/// l'un des deux index muet, texte trop court. [exploreResultsProvider] garde alors le filtre local.
final exploreMatchProvider = FutureProvider.autoDispose<ExploreMatch?>((ref) async {
  final query = ref.watch(exploreFiltersProvider.select((f) => f.query.trim()));
  if (query.length < kSearchMinChars) return null;
  final gateway = ref.watch(searchGatewayProvider);
  final waited = Completer<void>();
  final timer = Timer(kSearchDebounce, waited.complete);
  ref.onDispose(timer.cancel);
  await waited.future;
  final [places, wines] = await Future.wait([gateway.establishmentIds(query), gateway.wineIds(query)]);
  // Tout ou rien : deux onglets qui ne s'appuient pas sur le même moteur se contrediraient.
  if (places == null || wines == null) return null;
  return ExploreMatch(query: query, establishmentIds: places.toSet(), wineIds: wines.toSet());
});

@immutable
class ExploreResults {
  final List<PlaceHit> places;
  final List<WineOffer> wines;
  const ExploreResults({this.places = const [], this.wines = const []});
}

/// Résultats des deux onglets. Un vin reste s'il est trouvé (sur TOUS ses lieux) ET qu'au moins un
/// de ses lieux passe les filtres ; seuls ces lieux comptent ensuite (« Disponible chez », prix).
/// « Trouvé » = filtre local, plus les identifiants d'[exploreMatchProvider] s'ils répondent à la requête
/// COURANTE (attente, indisponible, texte court : filtre local seul, comme avant Algolia).
final exploreResultsProvider = Provider.autoDispose<ExploreResults>((ref) {
  final data = ref.watch(exploreDataProvider).value;
  if (data == null) return const ExploreResults();
  final f = ref.watch(exploreFiltersProvider);
  // Pendant le rechargement d'un FutureProvider, `valueOrNull` garde la réponse de la requête précédente.
  final match = ref.watch(exploreMatchProvider).valueOrNull;
  final found = match != null && match.query == f.query.trim() ? match : null;
  final now = DateTime.now();
  final hosts = f.eventCategory == null ? null : upcomingHosts(data.events, now)[f.eventCategory] ?? const <String>{};
  bool passes(PlaceHit p) => placePasses(p, f, categoryHosts: hosts, now: now);

  final places = [
    for (final p in ref.watch(_placesProvider).values)
      if (passes(p) && placeMatches(f.query, p, ExploreLabels.type(p.e.type), match: found)) p,
  ];
  final wines = [
    for (final o in ref.watch(_offersProvider))
      if (offerMatches(f.query, o, match: found))
        if (o.keepPlaces(passes) case final kept?) kept,
  ];
  return ExploreResults(places: sortPlaces(places, f.sort, f.query), wines: sortOffers(wines, f.sort, f.query));
});

@immutable
class ExploreBanner {
  final String? imageUrl;
  final int events, promos;
  const ExploreBanner({this.imageUrl, required this.events, required this.promos});
}

@immutable
class ExploreDiscovery {
  final List<PlaceHit> mustSee;
  /// Photos des 2 premiers vins de la carte de chaque lieu (vignettes des adresses incontournables).
  final Map<String, List<String>> thumbs;
  final List<WineOffer> topWines;
  /// `null` = aucune promotion active : la bannière est masquée.
  final ExploreBanner? banner;
  const ExploreDiscovery({this.mustSee = const [], this.thumbs = const {}, this.topWines = const [], this.banner});
}

final exploreDiscoveryProvider = Provider.autoDispose<ExploreDiscovery>((ref) {
  final data = ref.watch(exploreDataProvider).value;
  if (data == null) return const ExploreDiscovery();
  final places = ref.watch(_placesProvider);
  final hasPosition = ref.watch(explorePositionProvider).value != null;
  final now = DateTime.now();

  final active = activePromotions(data.promotions, places, now);
  final counts = bannerCounts(events: data.events, promotions: data.promotions, places: places, hasPosition: hasPosition, now: now);

  final byPlace = <String, List<WineListEntry>>{};
  for (final e in data.entries) {
    byPlace.putIfAbsent(e.establishmentId, () => []).add(e);
  }
  return ExploreDiscovery(
    mustSee: mustSee(places.values.toList()),
    // Les 2 premières entrées de la carte (rang), puis seulement celles qui ont une photo (§ 3.3).
    thumbs: {
      for (final MapEntry(key: id, value: list) in byPlace.entries)
        if ((list..sort((a, b) => a.rank.compareTo(b.rank))).take(2).map((e) => e.image).whereType<String>().toList() case final urls
            when urls.isNotEmpty)
          id: urls,
    },
    topWines: mostSearched(ref.watch(_offersProvider), max: 20),
    banner: active.isEmpty ? null : ExploreBanner(imageUrl: active.first.promo.image, events: counts.events, promos: counts.promos),
  );
});

/// « Dernières dégustations » : posts avec média, auteurs bloqués retirés (comme le fil).
final latestTastingsProvider = StreamProvider.autoDispose<List<PostModel>>((ref) {
  final blockedKey = ref.watch(userProvider.select((u) => (u.metadata?.bloquedUsers ?? const <String>[]).join(',')));
  final blocked = blockedKey.isEmpty ? const <String>{} : blockedKey.split(',').toSet();
  return ref
      .watch(postRepositoryProvider)
      .watchLatest(limit: kExploreTastings)
      .map((posts) => posts.where((p) => p.media.isNotEmpty && !blocked.contains(p.authorId)).toList());
});

/// Promotions actives de la liste p-045, avec leur établissement (nom et ville joints).
final activePromotionsProvider = Provider.autoDispose<List<(ExplorePromotion, EstablishmentModel)>>((ref) {
  final data = ref.watch(exploreDataProvider).value;
  if (data == null) return const [];
  final places = ref.watch(_placesProvider);
  return [for (final p in activePromotions(data.promotions, places, DateTime.now())) (p, places[p.promo.establishmentId]!.e)];
});

/// Fiche promotion p-046 ; `null` = document absent ou illisible.
final promotionDetailProvider = FutureProvider.autoDispose.family<(ExplorePromotion, EstablishmentModel?)?, String>((ref, id) async {
  final p = await ref.watch(exploreReaderProvider).promotion(id);
  if (p == null) return null;
  final estId = p.promo.establishmentId;
  return (p, estId.isEmpty ? null : await ref.watch(establishmentRepositoryProvider).fetchById(estId));
});

/// Compteur « Vins les plus recherchés » (spec § 2.4) : un utilisateur connecté qui ouvre un vin
/// depuis les résultats. Tir-et-oublie, une fois par vin et par session ; l'erreur est avalée.
class WineSearchCounter {
  final Future<void> Function(String wineId) _write;
  final String? Function() _uid;
  final Set<String> _sent = {};

  WineSearchCounter({required Future<void> Function(String wineId) write, required String? Function() uid})
      : _write = write,
        _uid = uid;

  void record(String wineId) {
    // Une clé contenant « / » est une entrée hors catalogue (`WineListEntry.key`) : aucun document à incrémenter.
    if (wineId.isEmpty || wineId.contains('/') || _uid() == null || !_sent.add(wineId)) return;
    unawaited(_send(wineId));
  }

  Future<void> _send(String wineId) async {
    try {
      await _write(wineId);
    } catch (e) {
      debugPrint('searchCount $wineId non enregistré: $e');
    }
  }
}

final wineSearchCounterProvider = Provider(
  (ref) => WineSearchCounter(write: ref.watch(exploreReaderProvider).incrementSearch, uid: () => FirebaseAuth.instance.currentUser?.uid),
);
