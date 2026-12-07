import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/provider/salon_provider.dart';

final eventRepositoryProvider = Provider((_) => EventRepository());

/// Tri de la feuille de filtres (« Trier par »).
enum EventSort { relevance, dateAsc, distance }

@immutable
class EventFilters {
  final String query;
  final EventCategory? category;
  /// Jour retenu dans la bande de dates ; null = tous les jours.
  final DateTime? day;
  final EventSort sort;
  /// Rayon en km ; null = pas de limite. Sans position connue, le filtre est ignoré.
  final double? maxDistanceKm;
  final bool partnersOnly;
  final bool withSeatsOnly;
  final bool freeOnly;

  const EventFilters({
    this.query = '',
    this.category,
    this.day,
    this.sort = EventSort.relevance,
    this.maxDistanceKm,
    this.partnersOnly = false,
    this.withSeatsOnly = false,
    this.freeOnly = false,
  });

  /// Ce que remet à zéro le bouton « Réinitialiser » : les critères de la feuille,
  /// pas la recherche ni le jour choisis en dehors d'elle.
  EventFilters cleared() => EventFilters(query: query, day: day);

  bool get hasSheetFilters =>
      category != null || sort != EventSort.relevance || maxDistanceKm != null || partnersOnly || withSeatsOnly || freeOnly;

  EventFilters copyWith({
    String? query,
    Object? category = _keep,
    Object? day = _keep,
    EventSort? sort,
    Object? maxDistanceKm = _keep,
    bool? partnersOnly,
    bool? withSeatsOnly,
    bool? freeOnly,
  }) =>
      EventFilters(
        query: query ?? this.query,
        category: category == _keep ? this.category : category as EventCategory?,
        day: day == _keep ? this.day : day as DateTime?,
        sort: sort ?? this.sort,
        maxDistanceKm: maxDistanceKm == _keep ? this.maxDistanceKm : maxDistanceKm as double?,
        partnersOnly: partnersOnly ?? this.partnersOnly,
        withSeatsOnly: withSeatsOnly ?? this.withSeatsOnly,
        freeOnly: freeOnly ?? this.freeOnly,
      );

  static const Object _keep = Object();
}

final eventFiltersProvider = StateProvider.autoDispose<EventFilters>((_) => const EventFilters());

/// Toute la collection (petite), en temps réel : recherche, filtres et tri se font en mémoire. Un chargement
/// unique laissait l'onglet (gardé monté par le shell) sans les modifications faites dans l'app pro.
final eventsProvider = StreamProvider.autoDispose<List<EventModel>>((ref) => ref.watch(eventRepositoryProvider).watchAll());

final myReservationsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final uid = ref.watch(userProvider.select((u) => u.user?.id));
  if (uid == null) return Stream.value(const <String>{});
  return ref.watch(eventRepositoryProvider).watchMyReservations(uid);
});

/// Position pour le filtre de distance ; jamais demandée à l'ouverture (cf. establishment_provider).
final _positionProvider = FutureProvider.autoDispose<(double, double)?>((ref) => ref.watch(lastKnownPositionProvider)());

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Coordonnées par établissement : l'événement n'en porte pas, mais il référence son
/// établissement qui, lui, a lat/lng.
final _establishmentPositionsProvider = FutureProvider.autoDispose<Map<String, (double, double)>>((ref) async {
  final all = await ref.watch(establishmentRepositoryProvider).fetchAll();
  return {
    for (final e in all)
      if (e.lat != null && e.lng != null) e.id: (e.lat!, e.lng!),
  };
});

/// Distance en km entre l'utilisateur et l'événement ; null si la position, l'établissement
/// ou ses coordonnées manquent — dans ce cas l'événement n'est jamais écarté par le filtre.
double? _distanceKm(EventModel e, (double, double)? pos, Map<String, (double, double)> positions) {
  if (pos == null) return null;
  final p = positions[e.establishmentId];
  if (p == null) return null;
  return distanceMeters(pos.$1, pos.$2, p.$1, p.$2) / 1000;
}

/// Liste affichée dans l'onglet « Tous ».
final filteredEventsProvider = Provider.autoDispose<List<EventModel>>((ref) {
  final all = ref.watch(eventsProvider).value ?? const <EventModel>[];
  final f = ref.watch(eventFiltersProvider);
  final pos = ref.watch(_positionProvider).value;
  final positions = ref.watch(_establishmentPositionsProvider).value ?? const <String, (double, double)>{};
  final q = normalize(f.query.trim());

  final now = DateTime.now();
  final list = all.where((e) {
    // « Tous » est une liste de découverte : un événement terminé n'y a pas sa place.
    // Les passés restent visibles dans « Mes réservations » (section « Passés »).
    if (e.isPast(now)) return false;
    if (f.category != null && e.category != f.category) return false;
    if (f.day != null && (e.startAt == null || !_sameDay(e.startAt!, f.day!))) return false;
    if (f.partnersOnly && !e.partner) return false;
    if (f.withSeatsOnly && e.isFull) return false;
    if (f.freeOnly && (!e.free || e.paidOnSite == true)) return false;
    if (f.maxDistanceKm != null) {
      final d = _distanceKm(e, pos, positions);
      if (d != null && d > f.maxDistanceKm!) return false;
    }
    if (q.isEmpty) return true;
    // Recherche libre sur le titre, le lieu, la ville et la catégorie.
    final haystack = normalize('${e.title} ${e.establishmentName} ${e.city} ${e.address} ${e.category.name}');
    return q.split(' ').where((w) => w.isNotEmpty).every(haystack.contains);
  }).toList();

  switch (f.sort) {
    case EventSort.dateAsc:
    case EventSort.relevance:
      // Sans moteur de pertinence, « Pertinence » = le plus proche dans le temps d'abord.
      list.sort((a, b) => (a.startAt ?? DateTime(2100)).compareTo(b.startAt ?? DateTime(2100)));
    case EventSort.distance:
      // Les événements sans distance connue passent en dernier plutôt que d'être écartés.
      list.sort((a, b) {
        final da = _distanceKm(a, pos, positions) ?? double.infinity;
        final db = _distanceKm(b, pos, positions) ?? double.infinity;
        return da == db ? (a.startAt ?? DateTime(2100)).compareTo(b.startAt ?? DateTime(2100)) : da.compareTo(db);
      });
  }
  return list;
});

/// Salons affichés dans l'onglet « Tous » : chip « Salon » ou aucune, recherche et jour. Un filtre propre aux évènements
/// (partenaires, places) les écarte.
final filteredSalonsProvider = Provider.autoDispose<List<SalonModel>>((ref) {
  final all = ref.watch(salonsProvider).valueOrNull ?? const <SalonModel>[];
  final f = ref.watch(eventFiltersProvider);
  if ((f.category != null && f.category != EventCategory.salon) || f.partnersOnly || f.withSeatsOnly) return const [];
  final words = normalize(f.query.trim()).split(' ').where((w) => w.isNotEmpty);
  DateTime date(DateTime d) => DateTime(d.year, d.month, d.day);
  return all.where((s) {
    if (f.freeOnly && s.price != 0) return false;
    if (f.day != null && (date(f.day!).isBefore(date(s.startAt)) || date(f.day!).isAfter(date(s.endAt)))) return false;
    final haystack = normalize('${s.name} ${s.city} ${s.address} salon');
    return words.every(haystack.contains);
  }).toList();
});

/// Onglet « Mes réservations », scindé en « À venir » / « Passés ».
final myEventsProvider = Provider.autoDispose<({List<EventModel> upcoming, List<EventModel> past})>((ref) {
  final all = ref.watch(eventsProvider).value ?? const <EventModel>[];
  final ids = ref.watch(myReservationsProvider).value ?? const <String>{};
  final now = DateTime.now();
  final mine = all.where((e) => ids.contains(e.id)).toList()
    ..sort((a, b) => (a.startAt ?? DateTime(2100)).compareTo(b.startAt ?? DateTime(2100)));
  return (
    upcoming: mine.where((e) => !e.isPast(now)).toList(),
    past: mine.where((e) => e.isPast(now)).toList(),
  );
});
