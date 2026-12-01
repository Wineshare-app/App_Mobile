import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// Le filtrage est testé au niveau du provider : c'est là qu'il vit, et la rangée de chips
/// n'est pas pilotable de façon fiable dans le viewport étiré d'un test widget.
void main() {
  late FakeFirebaseFirestore db;
  // Dates FUTURES : « Tous » écarte les événements terminés.
  final future = DateTime.now().add(const Duration(days: 30));
  final day14 = DateTime(future.year, future.month, future.day, 19);
  final day20 = day14.add(const Duration(days: 6, hours: -1));

  Future<void> seed() async {
    await db.collection(FsCollections.events).doc('soiree').set({
      'title': 'Soirée dégustation Bordeaux', 'category': 'soiree',
      'establishmentId': 'le-barav', 'establishmentName': 'Le Barav', 'city': 'Paris 3e',
      'startAt': Timestamp.fromDate(day14),
      'capacity': 30, 'registeredCount': 22, 'partner': true, 'vipCost': 50, 'free': false,
    });
    await db.collection(FsCollections.events).doc('atelier').set({
      'title': 'Atelier accords mets & vins', 'category': 'atelier',
      'establishmentId': 'la-cave-d-or', 'establishmentName': "La Cave d'Or", 'city': 'Lyon',
      'startAt': Timestamp.fromDate(day20),
      'capacity': 30, 'registeredCount': 30, 'partner': false, 'vipCost': 0, 'free': true,
    });
    // free (points VIP) mais payant en euros sur place : exclu du filtre « Gratuit ».
    await db.collection(FsCollections.events).doc('payant').set({
      'title': 'Dîner payant', 'category': 'soiree',
      'establishmentId': 'le-barav', 'establishmentName': 'Le Barav', 'city': 'Paris 3e',
      'startAt': Timestamp.fromDate(day20.add(const Duration(days: 1))),
      'capacity': 30, 'registeredCount': 30, 'partner': false, 'vipCost': 0, 'free': true,
      'paidOnSite': true, 'onSitePrice': 20,
    });
  }

  Future<ProviderContainer> container() async {
    final c = ProviderContainer(overrides: [
      eventRepositoryProvider.overrideWithValue(EventRepository(db)),
      establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
      lastKnownPositionProvider.overrideWithValue(() async => null),
    ]);
    addTearDown(c.dispose);
    await c.read(eventsProvider.future);
    c.listen(filteredEventsProvider, (_, _) {});
    return c;
  }

  List<String> titles(ProviderContainer c) => c.read(filteredEventsProvider).map((e) => e.title).toList();

  setUp(() async {
    db = FakeFirebaseFirestore();
    await seed();
  });

  test('sans filtre : les trois événements, du plus proche au plus lointain', () async {
    final c = await container();
    expect(titles(c), ['Soirée dégustation Bordeaux', 'Atelier accords mets & vins', 'Dîner payant']);
  });

  test('catégorie', () async {
    final c = await container();
    c.read(eventFiltersProvider.notifier).update((f) => f.copyWith(category: EventCategory.atelier));
    expect(titles(c), ['Atelier accords mets & vins']);
  });

  test('recherche : titre, lieu et ville, insensible à la casse et aux accents', () async {
    final c = await container();
    for (final q in ['lyon', 'LYON', 'cave', 'degustation']) {
      c.read(eventFiltersProvider.notifier).update((f) => f.copyWith(query: q));
      expect(titles(c).length, 1, reason: 'requête « $q »');
    }
    c.read(eventFiltersProvider.notifier).update((f) => f.copyWith(query: 'zzz'));
    expect(titles(c), isEmpty);
  });

  test('jour : ne garde que les événements de ce jour', () async {
    final c = await container();
    c.read(eventFiltersProvider.notifier).update((f) => f.copyWith(day: day20));
    expect(titles(c), ['Atelier accords mets & vins']);
  });

  test('interrupteurs : partenaires, places restantes, gratuit', () async {
    final c = await container();
    c.read(eventFiltersProvider.notifier).update((f) => f.copyWith(partnersOnly: true));
    expect(titles(c), ['Soirée dégustation Bordeaux']);

    c.read(eventFiltersProvider.notifier).state = const EventFilters(withSeatsOnly: true);
    expect(titles(c), ['Soirée dégustation Bordeaux']); // l'atelier est complet

    c.read(eventFiltersProvider.notifier).state = const EventFilters(freeOnly: true);
    expect(titles(c), ['Atelier accords mets & vins']);
  });

  test('« Réinitialiser » garde la recherche et le jour, efface le reste', () {
    const f = EventFilters(query: 'bordeaux', category: EventCategory.soiree, partnersOnly: true, freeOnly: true, sort: EventSort.distance);
    final cleared = f.cleared();
    expect(cleared.query, 'bordeaux');
    expect(cleared.category, isNull);
    expect(cleared.partnersOnly, false);
    expect(cleared.freeOnly, false);
    expect(cleared.sort, EventSort.relevance);
    expect(f.hasSheetFilters, true);
    expect(cleared.hasSheetFilters, false);
  });

  test('temps réel : un évènement modifié côté pro (passé → futur) apparaît sans recharger (recette 25/09)', () async {
    final past = DateTime.now().subtract(const Duration(days: 30));
    await db.collection(FsCollections.events).doc('salon').set({
      'title': 'Salon des vignobles bordelais', 'category': 'salon',
      'establishmentId': 'le-barav', 'establishmentName': 'Le Barav', 'city': 'Paris 3e',
      'startAt': Timestamp.fromDate(past), 'endAt': Timestamp.fromDate(past.add(const Duration(hours: 7))),
      'capacity': 100, 'registeredCount': 10, 'partner': true, 'vipCost': 30, 'free': false,
    });
    final c = await container();
    expect(titles(c), isNot(contains('Salon des vignobles bordelais')));

    final next = day14.add(const Duration(days: 2));
    await db.collection(FsCollections.events).doc('salon').update({
      'startAt': Timestamp.fromDate(next), 'endAt': Timestamp.fromDate(next.add(const Duration(hours: 7))),
    });
    await Future<void>.delayed(Duration.zero);
    expect(titles(c), contains('Salon des vignobles bordelais'));
  });

  test('mes réservations : scindées en à venir / passés', () async {
    final c = await container();
    await c.read(eventRepositoryProvider).join(eventId: 'soiree', uid: 'u1');
    await c.read(eventRepositoryProvider).join(eventId: 'atelier', uid: 'u1');
    // `myEventsProvider` dépend de l'utilisateur connecté : on vérifie ici la seule partie
    // testable sans skeleton, le découpage temporel du modèle.
    final all = await c.read(eventsProvider.future);
    final between = day14.add(const Duration(days: 1));
    expect(all.where((e) => e.isPast(between)).map((e) => e.id), ['soiree']);
    expect(all.where((e) => !e.isPast(between)).map((e) => e.id), ['atelier', 'payant']);
  });
}
